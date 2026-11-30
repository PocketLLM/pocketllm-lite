/// The provider contract every web-search adapter implements, plus the error
/// classes the router uses to decide when to fail over.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException, HandshakeException;
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../network_gateway.dart';
import '../network_policy_service.dart';
import 'search_schema.dart';

// ---------------------------------------------------------------------------
// Errors
// ---------------------------------------------------------------------------

/// Base class for every failure a provider reports. The router fails over to
/// the next provider for all of them.
class SearchProviderException implements Exception {
  const SearchProviderException(
    this.providerId,
    this.message, {
    this.statusCode,
  });

  final String providerId;
  final String message;
  final int? statusCode;

  /// Short machine-readable kind used in attempt logs and the UI.
  String get kind => 'error';

  @override
  String toString() =>
      '$providerId: $message${statusCode == null ? '' : ' (HTTP $statusCode)'}';
}

/// 401/403: the key is missing, wrong or revoked.
class AuthError extends SearchProviderException {
  const AuthError(super.providerId, super.message, {super.statusCode});
  @override
  String get kind => 'auth';
}

/// 429 or 402, a quota page or a DuckDuckGo "202 anomaly" block.
class RateLimitError extends SearchProviderException {
  const RateLimitError(
    super.providerId,
    super.message, {
    super.statusCode,
    this.retryAfter,
  });

  final Duration? retryAfter;
  @override
  String get kind => 'rate_limit';
}

/// 5xx, timeouts, DNS/socket failures or an unreachable self-hosted server.
class ProviderUnavailableError extends SearchProviderException {
  const ProviderUnavailableError(
    super.providerId,
    super.message, {
    super.statusCode,
    this.transient = true,
  });

  /// Whether a short retry might succeed (timeouts and 5xx are transient,
  /// "JSON output disabled" on a SearXNG instance is not).
  final bool transient;
  @override
  String get kind => 'unavailable';
}

/// The provider needs a key or URL that is not set.
class ProviderNotConfiguredError extends SearchProviderException {
  const ProviderNotConfiguredError(super.providerId, super.message);
  @override
  String get kind => 'not_configured';
}

/// The provider answered with something we could not parse.
class InvalidResponseError extends SearchProviderException {
  const InvalidResponseError(super.providerId, super.message,
      {super.statusCode});
  @override
  String get kind => 'invalid_response';
}

/// Refused by the app's network policy (Strict Offline, web search disabled).
class SearchBlockedError extends SearchProviderException {
  const SearchBlockedError(super.providerId, super.message);
  @override
  String get kind => 'blocked';
}

/// Maps an HTTP status to the error class the router understands, or null
/// for success.
SearchProviderException? classifyHttpStatus(
  String providerId,
  int status, {
  String? body,
  Map<String, String> headers = const {},
}) {
  if (status >= 200 && status < 300) return null;
  final detail = _shortDetail(body);
  if (status == 401 || status == 403) {
    return AuthError(
      providerId,
      status == 401
          ? 'The API key was rejected$detail'
          : 'Access denied$detail',
      statusCode: status,
    );
  }
  if (status == 429 || status == 402) {
    return RateLimitError(
      providerId,
      status == 402
          ? 'Quota or credits exhausted$detail'
          : 'Rate limited$detail',
      statusCode: status,
      retryAfter: _parseRetryAfter(headers['retry-after']),
    );
  }
  if (status == 408 || status >= 500) {
    return ProviderUnavailableError(
      providerId,
      'Server error$detail',
      statusCode: status,
    );
  }
  return ProviderUnavailableError(
    providerId,
    'Request rejected$detail',
    statusCode: status,
    transient: false,
  );
}

String _shortDetail(String? body) {
  if (body == null || body.trim().isEmpty) return '';
  var text = body.trim();
  try {
    final decoded = jsonDecode(text);
    if (decoded is Map) {
      final candidate = decoded['error'] ??
          decoded['message'] ??
          decoded['detail'] ??
          decoded['readableMessage'];
      if (candidate is Map) {
        text = (candidate['message'] ?? candidate.toString()).toString();
      } else if (candidate != null) {
        text = candidate.toString();
      }
    }
  } on FormatException {
    // Plain text or HTML body.
  }
  text = text.replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll(
        RegExp(r'\s+'),
        ' ',
      );
  if (text.length > 140) text = '${text.substring(0, 137)}...';
  return text.isEmpty ? '' : ': $text';
}

Duration? _parseRetryAfter(String? raw) {
  if (raw == null) return null;
  final seconds = int.tryParse(raw.trim());
  if (seconds != null) return Duration(seconds: seconds.clamp(0, 3600));
  return null;
}

// ---------------------------------------------------------------------------
// HTTP helper
// ---------------------------------------------------------------------------

/// Thin wrapper around [NetworkGateway] so every provider call is policy
/// checked, audited and turned into a [SearchProviderException] on failure.
class SearchHttp {
  SearchHttp(this.gateway);

  final NetworkGateway gateway;

  static const String userAgent =
      'PocketLLM-Lite/1.0 (on-device assistant; +https://pocketllm-lite.vercel.app)';

  Future<http.Response> get(
    String providerId,
    Uri uri, {
    Map<String, String> headers = const {},
    String infoSent = 'Search query text',
    ConnectionPurpose purpose = ConnectionPurpose.webSearch,
  }) {
    return _guard(
      providerId,
      () => gateway.get(
        uri,
        purpose: purpose,
        trigger: 'search_$providerId',
        infoSent: infoSent,
        headers: {'User-Agent': userAgent, ...headers},
      ),
    );
  }

  Future<http.Response> post(
    String providerId,
    Uri uri, {
    Map<String, String> headers = const {},
    Object? jsonBody,
    String? formBody,
    String infoSent = 'Search query text',
    ConnectionPurpose purpose = ConnectionPurpose.webSearch,
  }) {
    return _guard(
      providerId,
      () => gateway.post(
        uri,
        purpose: purpose,
        trigger: 'search_$providerId',
        infoSent: infoSent,
        headers: {
          'User-Agent': userAgent,
          if (jsonBody != null) 'Content-Type': 'application/json',
          if (formBody != null)
            'Content-Type': 'application/x-www-form-urlencoded',
          ...headers,
        },
        body: jsonBody != null ? jsonEncode(jsonBody) : formBody,
      ),
    );
  }

  /// Sends [request] and throws the classified error for non-2xx statuses.
  Future<dynamic> getJson(
    String providerId,
    Uri uri, {
    Map<String, String> headers = const {},
    String infoSent = 'Search query text',
  }) async {
    final response = await get(
      providerId,
      uri,
      headers: {'Accept': 'application/json', ...headers},
      infoSent: infoSent,
    );
    return decodeJsonOrThrow(providerId, response);
  }

  Future<dynamic> postJson(
    String providerId,
    Uri uri,
    Object body, {
    Map<String, String> headers = const {},
    String infoSent = 'Search query text',
  }) async {
    final response = await post(
      providerId,
      uri,
      headers: {'Accept': 'application/json', ...headers},
      jsonBody: body,
      infoSent: infoSent,
    );
    return decodeJsonOrThrow(providerId, response);
  }

  static void throwForStatus(String providerId, http.Response response) {
    final error = classifyHttpStatus(
      providerId,
      response.statusCode,
      body: response.body,
      headers: response.headers,
    );
    if (error != null) throw error;
  }

  static dynamic decodeJsonOrThrow(String providerId, http.Response response) {
    throwForStatus(providerId, response);
    try {
      return jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
    } on FormatException {
      throw InvalidResponseError(
        providerId,
        'Expected JSON but got something else',
        statusCode: response.statusCode,
      );
    }
  }

  Future<T> _guard<T>(String providerId, Future<T> Function() send) async {
    try {
      return await send();
    } on NetworkPolicyError catch (error) {
      throw SearchBlockedError(providerId, error.message);
    } on SocketException catch (error) {
      throw ProviderUnavailableError(
        providerId,
        'Could not reach the server (${error.osError?.message ?? error.message})',
      );
    } on HandshakeException {
      throw ProviderUnavailableError(providerId, 'TLS handshake failed');
    } on http.ClientException catch (error) {
      throw ProviderUnavailableError(providerId, error.message);
    }
  }
}

// ---------------------------------------------------------------------------
// Provider contract
// ---------------------------------------------------------------------------

/// What a provider can do natively. The router fills the gaps (post-filters
/// domains, fetches page content with an extractor).
class ProviderCapabilities {
  const ProviderCapabilities({
    this.content = false,
    this.domainFilters = false,
    this.region = false,
    this.timeRange = false,
    this.deep = false,
  });

  /// Returns page text/markdown when `include_content` is set.
  final bool content;
  final bool domainFilters;
  final bool region;
  final bool timeRange;
  final bool deep;
}

/// Static description of a provider shown in Settings and in `.env.example`.
class ProviderInfo {
  const ProviderInfo({
    required this.id,
    required this.name,
    required this.tier,
    required this.priority,
    required this.blurb,
    this.keyEnvVar,
    this.baseUrlEnvVar,
    this.extraEnvVars = const {},
    this.keyRequired = false,
    this.keyOptional = false,
    this.selfHosted = false,
    this.hosts = const [],
    this.docsUrl,
    this.signupUrl,
    this.freeTierNote,
    this.capabilities = const ProviderCapabilities(),
    this.defaultEnabled = true,
    this.specialized = false,
  });

  final String id;
  final String name;
  final SearchTier tier;

  /// Lower runs first inside the same tier.
  final int priority;
  final String blurb;

  /// Environment variable holding the API key (`TAVILY_API_KEY`).
  final String? keyEnvVar;

  /// Environment variable holding a base URL (`SEARXNG_BASE_URL`).
  final String? baseUrlEnvVar;

  /// Extra settings such as `{'zone': 'BRIGHTDATA_SERP_ZONE'}`.
  final Map<String, String> extraEnvVars;
  final bool keyRequired;

  /// A key raises limits but the provider also works without one.
  final bool keyOptional;
  final bool selfHosted;

  /// Hosts the provider contacts, for the confirmation dialog.
  final List<String> hosts;
  final String? docsUrl;
  final String? signupUrl;
  final String? freeTierNote;
  final ProviderCapabilities capabilities;
  final bool defaultEnabled;

  /// Wikipedia / arXiv: only joins the general chain as a late fallback.
  final bool specialized;

  /// Needs nothing from the user to work.
  bool get keyless => !keyRequired && !selfHosted;
}

/// A web-search adapter. Subclasses implement [performSearch]; callers use
/// [search], which adds the timeout, retry with backoff and error
/// classification.
abstract class WebSearchProvider {
  WebSearchProvider({
    Future<void> Function(Duration)? delay,
    this.maxRetries = 1,
  }) : _delay = delay ?? Future<void>.delayed;

  ProviderInfo get info;
  String get id => info.id;

  final int maxRetries;
  final Future<void> Function(Duration) _delay;
  final math.Random _jitter = math.Random();

  Duration timeoutFor(SearchRequest request) =>
      request.searchDepth == SearchDepth.deep || request.includeContent
          ? const Duration(seconds: 30)
          : const Duration(seconds: 15);

  /// Whether this provider has what it needs (key, URL) to be tried.
  bool isConfigured(ProviderConfig config) {
    if (info.keyRequired && !config.hasKey) return false;
    if (info.selfHosted &&
        (config.baseUrl == null || config.baseUrl!.trim().isEmpty)) {
      return false;
    }
    return true;
  }

  /// The hosts a request will contact, for disclosure in the UI.
  List<String> hostsFor(ProviderConfig config) {
    final base = Uri.tryParse(config.baseUrl ?? '');
    if (info.selfHosted && base != null && base.host.isNotEmpty) {
      return [base.host];
    }
    return info.hosts;
  }

  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  );

  Future<SearchResponse> search(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    if (!isConfigured(config)) {
      throw ProviderNotConfiguredError(
        id,
        info.keyRequired ? 'No API key is set' : 'No server address is set',
      );
    }
    final stopwatch = Stopwatch()..start();
    var attempt = 0;
    while (true) {
      try {
        final response =
            await performSearch(request, config).timeout(timeoutFor(request));
        return response.copyWith(
          latencyMs: response.latencyMs > 0
              ? response.latencyMs
              : stopwatch.elapsedMilliseconds,
        );
      } on SearchProviderException catch (error) {
        final retryable = error is ProviderUnavailableError &&
            error.transient &&
            attempt < maxRetries;
        if (!retryable) rethrow;
      } on TimeoutException {
        if (attempt >= maxRetries) {
          throw ProviderUnavailableError(id, 'Timed out');
        }
      } on FormatException catch (error) {
        throw InvalidResponseError(id, error.message);
      } on TypeError {
        throw InvalidResponseError(id, 'Unexpected response shape');
      }
      final base = 400 * math.pow(2, attempt).toInt();
      await _delay(Duration(milliseconds: base + _jitter.nextInt(250)));
      attempt++;
    }
  }
}

/// Turns a URL into clean Markdown (Crawl4AI, Jina Reader, TinyFish Fetch,
/// Firecrawl scrape, Browserbase).
abstract class ContentExtractor {
  ProviderInfo get info;
  String get id => info.id;

  bool isConfigured(ProviderConfig config) {
    if (info.keyRequired && !config.hasKey) return false;
    if (info.selfHosted &&
        (config.baseUrl == null || config.baseUrl!.trim().isEmpty)) {
      return false;
    }
    return true;
  }

  /// Returns Markdown for [url] or throws a [SearchProviderException].
  Future<String> extract(Uri url, ProviderConfig config);
}

// ---------------------------------------------------------------------------
// Small parsing helpers shared by adapters
// ---------------------------------------------------------------------------

String asString(Object? value) => value is String ? value : '';

double? asDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse(asString(value));

List<Map<String, dynamic>> asMapList(Object? value) => value is List
    ? value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList()
    : const [];

Map<String, dynamic> asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

/// Decodes the HTML entities that show up in snippets and strips tags.
String cleanText(String raw) {
  var text = raw.replaceAll(RegExp(r'<[^>]+>'), '');
  text = text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#x27;', "'")
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAllMapped(
        RegExp(r'&#(\d+);'),
        (m) => String.fromCharCode(int.tryParse(m.group(1)!) ?? 32),
      )
      .replaceAllMapped(
        RegExp(r'&#x([0-9a-fA-F]+);'),
        (m) => String.fromCharCode(int.tryParse(m.group(1)!, radix: 16) ?? 32),
      )
      .replaceAll('&amp;', '&');
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Keeps only http(s) results with a title or snippet, drops duplicates.
List<SearchResult> tidyResults(Iterable<SearchResult> raw, {int? limit}) {
  final seen = <String>{};
  final out = <SearchResult>[];
  for (final result in raw) {
    final uri = Uri.tryParse(result.url.trim());
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) {
      continue;
    }
    if (uri.host.isEmpty) continue;
    final key = '${uri.host.toLowerCase()}${uri.path}'.replaceAll(
      RegExp(r'/$'),
      '',
    );
    if (!seen.add(key)) continue;
    final title = cleanText(result.title);
    final snippet = cleanText(result.snippet);
    if (title.isEmpty && snippet.isEmpty) continue;
    out.add(
      SearchResult(
        title: title.isEmpty ? uri.host : title,
        url: result.url.trim(),
        snippet: snippet,
        content: result.content,
        publishedDate: result.publishedDate,
        score: result.score,
      ),
    );
    if (limit != null && out.length >= limit) break;
  }
  return out;
}

/// `day` → `qdr:d` style filters used by Google SERP APIs.
String? googleTbs(SearchTimeRange? range) => switch (range) {
      SearchTimeRange.day => 'qdr:d',
      SearchTimeRange.week => 'qdr:w',
      SearchTimeRange.month => 'qdr:m',
      SearchTimeRange.year => 'qdr:y',
      null => null,
    };

/// ISO date for "now minus [range]", for APIs that take a start date.
String? startDateFor(SearchTimeRange? range, {DateTime? now}) {
  if (range == null) return null;
  final base = (now ?? DateTime.now()).toUtc();
  final start = switch (range) {
    SearchTimeRange.day => base.subtract(const Duration(days: 1)),
    SearchTimeRange.week => base.subtract(const Duration(days: 7)),
    SearchTimeRange.month => base.subtract(const Duration(days: 31)),
    SearchTimeRange.year => base.subtract(const Duration(days: 365)),
  };
  return start.toIso8601String();
}

/// Joins a configured base URL with a path, tolerating trailing slashes.
Uri joinBase(String base, String path, [Map<String, String>? query]) {
  final trimmed = base.trim().replaceAll(RegExp(r'/+$'), '');
  final uri = Uri.parse('$trimmed$path');
  return query == null ? uri : uri.replace(queryParameters: query);
}

/// Best-guess BCP 47 locale for a country code (`de` → `de-DE`), for engines
/// that filter by language rather than by country.
String? regionLocale(String? region) {
  if (region == null) return null;
  const languageFor = {
    'us': 'en',
    'gb': 'en',
    'uk': 'en',
    'au': 'en',
    'ca': 'en',
    'in': 'en',
    'ie': 'en',
    'nz': 'en',
    'sg': 'en',
    'za': 'en',
    'de': 'de',
    'at': 'de',
    'ch': 'de',
    'fr': 'fr',
    'be': 'fr',
    'es': 'es',
    'mx': 'es',
    'ar': 'es',
    'it': 'it',
    'nl': 'nl',
    'pt': 'pt',
    'br': 'pt',
    'jp': 'ja',
    'kr': 'ko',
    'cn': 'zh',
    'tw': 'zh',
    'ru': 'ru',
    'pl': 'pl',
    'se': 'sv',
    'no': 'nb',
    'dk': 'da',
    'fi': 'fi',
    'tr': 'tr',
    'id': 'id',
  };
  final language = languageFor[region];
  if (language == null) return null;
  final country = region == 'uk' ? 'GB' : region.toUpperCase();
  return '$language-$country';
}

/// Country names some APIs want instead of ISO codes (Tavily).
const Map<String, String> isoCountryNames = {
  'us': 'united states',
  'gb': 'united kingdom',
  'uk': 'united kingdom',
  'de': 'germany',
  'fr': 'france',
  'es': 'spain',
  'it': 'italy',
  'nl': 'netherlands',
  'in': 'india',
  'jp': 'japan',
  'kr': 'south korea',
  'cn': 'china',
  'br': 'brazil',
  'mx': 'mexico',
  'ca': 'canada',
  'au': 'australia',
  'ru': 'russia',
  'se': 'sweden',
  'ch': 'switzerland',
  'at': 'austria',
  'be': 'belgium',
  'pl': 'poland',
  'pt': 'portugal',
  'tr': 'turkey',
  'sg': 'singapore',
  'za': 'south africa',
  'ar': 'argentina',
  'id': 'indonesia',
  'nz': 'new zealand',
  'ie': 'ireland',
  'no': 'norway',
  'dk': 'denmark',
  'fi': 'finland',
};
