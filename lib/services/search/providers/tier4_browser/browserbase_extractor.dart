import '../../base.dart';
import '../../search_schema.dart';

/// Browserbase Fetch API (https://docs.browserbase.com/reference/api/fetch-page).
///
/// A real browser renders the page, so this reads client-side rendered sites
/// that plain readers return empty. The router only calls it after the
/// lighter extractors failed or returned almost nothing.
class BrowserbaseExtractor extends ContentExtractor {
  BrowserbaseExtractor(this.http);

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'browserbase',
    name: 'Browserbase',
    tier: SearchTier.browser,
    priority: 20,
    blurb: 'Cloud browser for JavaScript-heavy pages. Used as a last resort.',
    keyEnvVar: 'BROWSERBASE_API_KEY',
    extraEnvVars: {'project_id': 'BROWSERBASE_PROJECT_ID'},
    keyRequired: true,
    hosts: ['api.browserbase.com'],
    docsUrl: 'https://docs.browserbase.com/reference/introduction',
    signupUrl: 'https://www.browserbase.com/sign-up',
    capabilities: ProviderCapabilities(content: true),
  );

  @override
  ProviderInfo get info => staticInfo;

  @override
  Future<String> extract(Uri url, ProviderConfig config) async {
    final data = asMap(
      await http.postJson(
        id,
        Uri.https('api.browserbase.com', '/v1/fetch'),
        {
          'url': url.toString(),
          'format': 'markdown',
          'allowRedirects': true,
          if (config.extra('project_id') != null)
            'projectId': config.extra('project_id'),
        },
        headers: {'X-BB-API-Key': config.apiKey!.trim()},
        infoSent: 'Address of the page to read',
      ),
    );
    final status = data['statusCode'];
    if (status is int && status >= 400) {
      // The target site's status, not Browserbase's: never an auth error.
      throw ProviderUnavailableError(
        id,
        'The page returned HTTP $status',
        transient: false,
      );
    }
    final content = data['content'];
    final text = content is String ? content : '';
    if (text.trim().isEmpty) {
      throw InvalidResponseError(id, 'The page rendered with no text');
    }
    return text;
  }
}
