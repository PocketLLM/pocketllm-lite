import 'dart:convert';
import '../core/build_config.dart';
import 'inference_service.dart' show ToolSchema;
import 'intent_action_service.dart';
import 'json_schema_validator.dart';
import 'local_app_connector_service.dart';
import 'natural_date_parser.dart';
import 'network_gateway.dart';
import 'network_policy_service.dart';
import 'safe_math_expression.dart';
import 'device_spec_service.dart';
import 'device_telemetry_service.dart';
import 'app_secret_service.dart';
import 'device_tool_action_service.dart';
import 'tool_permission_store.dart';
import 'search/search_module.dart';

enum ToolRiskLevel { low, medium, high }

class ToolDefinition {
  final String name;
  final String description;
  final Map<String, dynamic> parameters;
  final Future<String> Function(Map<String, dynamic> args) handler;
  final bool requiresNetwork;
  final bool requiresConfirmation;
  final bool isExternalHandoff;
  final ToolRiskLevel riskLevel;
  final String networkScope;

  final String? _networkHost;
  final String? _dataSent;

  /// Computes [networkHost] at call time, for tools whose destination
  /// depends on settings (web search goes to whichever provider is first).
  final String? Function()? networkHostResolver;

  /// Computes [dataSent] at call time.
  final String? Function()? dataSentResolver;

  /// Runs before the Strict Offline check and the confirmation dialog, so
  /// resolvers can refresh what they show.
  final Future<void> Function()? prepare;

  /// External host this tool contacts, when it is known. Used to refuse the
  /// call under Strict Offline *before* asking the user, and to show the
  /// destination in the confirmation dialog.
  String? get networkHost => networkHostResolver?.call() ?? _networkHost;

  /// Plain-language description of what leaves the device when it runs.
  String? get dataSent => dataSentResolver?.call() ?? _dataSent;
  final String filesystemScope;
  final String deviceScope;
  final Duration timeout;

  ToolDefinition({
    required this.name,
    required this.description,
    required this.parameters,
    required this.handler,
    this.requiresNetwork = false,
    this.requiresConfirmation = false,
    this.isExternalHandoff = false,
    this.riskLevel = ToolRiskLevel.low,
    this.networkScope = 'none',
    String? networkHost,
    String? dataSent,
    this.networkHostResolver,
    this.dataSentResolver,
    this.prepare,
    this.filesystemScope = 'none',
    this.deviceScope = 'none',
    this.timeout = const Duration(seconds: 15),
  })  : _networkHost = networkHost,
        _dataSent = dataSent;
}

class ParsedToolCall {
  final String id;
  final String name;
  final Map<String, dynamic> arguments;

  const ParsedToolCall({
    required this.id,
    required this.name,
    required this.arguments,
  });
}

class ToolExecutionResult {
  final ParsedToolCall call;
  final bool success;
  final String? output;
  final String? error;
  final int? durationMs;
  final bool blockedByPolicy;

  const ToolExecutionResult({
    required this.call,
    required this.success,
    this.output,
    this.error,
    this.durationMs,
    this.blockedByPolicy = false,
  });

  String get modelContent => jsonEncode({
        'tool_call_id': call.id,
        'tool': call.name,
        'success': success,
        if (success) 'output': output else 'error': error,
      });
}

class ToolCallingService {
  final Map<String, ToolDefinition> _tools = {};
  final NetworkGateway _network;
  final DeviceSpecService _deviceSpecs;
  final DeviceTelemetryService _telemetry;
  final LocalAppConnectorService _connectors;
  final AppSecretService _secrets;
  final DeviceToolActionService _deviceActions;
  final IntentActionService _intents;
  final NetworkPolicyService _policy;
  final Future<String> Function(String query)? _ragSearchHandler;
  final Future<String> Function(String personaId, String task)? _handoffHandler;
  final Future<String> Function(String skillId)? _skillLoaderHandler;

  /// Routes `web_search`, `fetch_url`, `wikipedia_search` and
  /// `arxiv_search` across the configured providers with fallback.
  late final SearchRouter searchRouter;

  ToolCallingService({
    NetworkGateway? network,
    DeviceSpecService? deviceSpecs,
    DeviceTelemetryService? telemetry,
    LocalAppConnectorService? connectors,
    AppSecretService? secrets,
    DeviceToolActionService? deviceActions,
    IntentActionService? intents,
    NetworkPolicyService? networkPolicy,
    Future<String> Function(String query)? ragSearchHandler,
    Future<String> Function(String personaId, String task)? handoffHandler,
    Future<String> Function(String skillId)? skillLoaderHandler,
    SearchRouter? searchRouter,
  })  : _intents = intents ?? PlatformIntentActionService(),
        _network = network ?? NetworkGateway(),
        _policy = networkPolicy ?? NetworkPolicyService(),
        _deviceSpecs = deviceSpecs ?? DeviceSpecService(),
        _telemetry = telemetry ?? DeviceTelemetryService(),
        _connectors = connectors ?? LocalAppConnectorService(),
        _secrets = secrets ?? const AppSecretService(),
        _deviceActions = deviceActions ?? PlatformDeviceToolActionService(),
        _ragSearchHandler = ragSearchHandler,
        _handoffHandler = handoffHandler,
        _skillLoaderHandler = skillLoaderHandler {
    this.searchRouter = searchRouter ??
        buildSearchRouter(
          gateway: _network,
          configSource: AppSearchConfigSource(
            secrets: _secrets,
            webSearchAllowed: () => _policy.isTavilySearchEnabled,
          ),
        );
    _registerDefaultTools();
    _registerSearchTools();
    _registerIntentTools();
    _registerConnectorTools();
  }

  /// Tools that open another app for the person to finish. They are not
  /// offered to a model unless the person enabled them (see
  /// ToolPermissionStore), and every use asks for confirmation first.
  void _registerIntentTools() {
    Future<String> opened(bool ok, String what) async {
      if (!ok) {
        throw StateError('No app on this phone can handle: $what.');
      }
      return jsonEncode({'opened': what});
    }

    registerTool(
      ToolDefinition(
        name: IntentToolCatalog.setTimer,
        description: 'Open the clock app with a countdown timer ready to '
            'start. The user presses start. Input: {"seconds": 300, "label": "tea"}',
        parameters: {
          'type': 'object',
          'properties': {
            'seconds': {'type': 'integer', 'minimum': 1, 'maximum': 86400},
            'label': {'type': 'string', 'maxLength': 60},
          },
          'required': ['seconds'],
        },
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        deviceScope: 'android-intent:set-timer',
        handler: (args) async => opened(
          await _intents.setTimer(
            seconds: args['seconds'] as int,
            label: (args['label'] as String?) ?? '',
          ),
          'the timer screen',
        ),
      ),
    );
    registerTool(
      ToolDefinition(
        name: IntentToolCatalog.setAlarm,
        description: 'Open the clock app with an alarm ready to save. The '
            'user saves it. Input: {"hour": 7, "minute": 30, "label": "gym"}',
        parameters: {
          'type': 'object',
          'properties': {
            'hour': {'type': 'integer', 'minimum': 0, 'maximum': 23},
            'minute': {'type': 'integer', 'minimum': 0, 'maximum': 59},
            'label': {'type': 'string', 'maxLength': 60},
          },
          'required': ['hour', 'minute'],
        },
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        deviceScope: 'android-intent:set-alarm',
        handler: (args) async => opened(
          await _intents.setAlarm(
            hour: args['hour'] as int,
            minute: args['minute'] as int,
            label: (args['label'] as String?) ?? '',
          ),
          'the alarm screen',
        ),
      ),
    );
    registerTool(
      ToolDefinition(
        name: IntentToolCatalog.searchMaps,
        description: 'Open the maps app searching for a place or address. '
            'Input: {"query": "coffee near me"}',
        parameters: {
          'type': 'object',
          'properties': {
            'query': {'type': 'string', 'minLength': 1, 'maxLength': 200},
          },
          'required': ['query'],
        },
        requiresConfirmation: true,
        isExternalHandoff: true,
        riskLevel: ToolRiskLevel.medium,
        deviceScope: 'android-intent:maps',
        dataSent: 'The search text is handed to your maps app.',
        handler: (args) async => opened(
          await _intents.openMap(args['query'] as String),
          'the maps app',
        ),
      ),
    );
    registerTool(
      ToolDefinition(
        name: IntentToolCatalog.dialNumber,
        description: 'Open the phone dialer with a number typed in. It does '
            'not place the call; the user presses call. Input: {"number": "+1 555 0100"}',
        parameters: {
          'type': 'object',
          'properties': {
            'number': {
              'type': 'string',
              'pattern': r'^\+?[0-9 ()\-]{3,20}$',
            },
          },
          'required': ['number'],
        },
        requiresConfirmation: true,
        isExternalHandoff: true,
        riskLevel: ToolRiskLevel.high,
        deviceScope: 'android-intent:dial',
        dataSent: 'The number is typed into your dialer. No call is made.',
        handler: (args) async => opened(
          await _intents.dial(args['number'] as String),
          'the dialer',
        ),
      ),
    );
  }

  void _registerDefaultTools() {
    // 1. Calculator Tool
    registerTool(
      ToolDefinition(
        name: 'calculator',
        description:
            'Evaluate mathematical expressions. Input format: {"expression": "math expression to calculate, e.g. (12 + 8) * 5"}',
        parameters: {
          'type': 'object',
          'properties': {
            'expression': {
              'type': 'string',
              'description': 'The math expression to evaluate',
            },
          },
          'required': ['expression'],
        },
        handler: (args) async {
          final expr = args['expression'] as String? ?? '';
          final result = _evaluateBasicExpression(expr);
          return 'Calculation result for "$expr": $result';
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'clipboard',
        description:
            'Copy text to the system clipboard after the user confirms. Input format: {"text":"text to copy"}',
        parameters: {
          'type': 'object',
          'properties': {
            'text': {'type': 'string'},
          },
          'required': ['text'],
        },
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        deviceScope: 'clipboard-write',
        handler: (args) async {
          final value = (args['text'] as String).trim();
          await _deviceActions.copyToClipboard(value);
          return jsonEncode({'copied': true, 'characters': value.length});
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'notes',
        description:
            'Create a persistent local note after the user confirms. Input format: {"title":"note title","content":"note content"}',
        parameters: {
          'type': 'object',
          'properties': {
            'title': {'type': 'string'},
            'content': {'type': 'string'},
          },
          'required': ['title', 'content'],
        },
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        filesystemScope: 'app-private-note-storage-write',
        handler: (args) async {
          final note = await _deviceActions.createNote(
            args['title'] as String,
            args['content'] as String,
          );
          return jsonEncode(note);
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'reminders',
        description:
            'Schedule a local notification after confirmation. scheduled_at must be an ISO 8601 date-time with an explicit offset. Input format: {"title":"title","body":"details","scheduled_at":"2026-08-25T18:30:00+02:00"}',
        parameters: {
          'type': 'object',
          'properties': {
            'title': {'type': 'string'},
            'body': {'type': 'string'},
            'scheduled_at': {'type': 'string'},
          },
          'required': ['title', 'body', 'scheduled_at'],
        },
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        deviceScope: 'local-notification-schedule',
        timeout: const Duration(seconds: 30),
        handler: (args) async {
          final raw = (args['scheduled_at'] as String).trim();
          final looksBareIso =
              RegExp(r'^\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}').hasMatch(raw);
          DateTime? when;
          if (looksBareIso) {
            when = DateTime.tryParse(raw);
            if (when == null || !NaturalDateParser.hasExplicitOffset(raw)) {
              throw const FormatException(
                'scheduled_at must include Z or an explicit UTC offset.',
              );
            }
          } else {
            when = NaturalDateParser.parseDateTime(raw);
            if (when == null) {
              throw const FormatException(
                'scheduled_at must include Z or an explicit UTC offset, or a clear relative time like "in 20 minutes".',
              );
            }
          }
          final id = await _deviceActions.scheduleReminder(
            args['title'] as String,
            args['body'] as String,
            when,
          );
          return jsonEncode({
            'scheduled': true,
            'notification_id': id,
            'scheduled_at': when.toIso8601String(),
          });
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'draft_email',
        description:
            'Open the system email composer with a draft. It never sends automatically. Input format: {"recipient":"name@example.com","subject":"subject","body":"message"}',
        parameters: {
          'type': 'object',
          'properties': {
            'recipient': {'type': 'string'},
            'subject': {'type': 'string'},
            'body': {'type': 'string'},
          },
          'required': ['recipient', 'subject', 'body'],
        },
        requiresConfirmation: true,
        isExternalHandoff: true,
        riskLevel: ToolRiskLevel.medium,
        deviceScope: 'external-email-composer',
        handler: (args) async {
          await _deviceActions.openEmailDraft(
            recipient: args['recipient'] as String,
            subject: args['subject'] as String,
            body: args['body'] as String,
          );
          return jsonEncode({'draft_opened': true, 'sent': false});
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'open_url',
        description:
            'Open an HTTP or HTTPS URL in the system browser after confirmation. Strict Offline is enforced. Input format: {"url":"https://example.com"}',
        parameters: {
          'type': 'object',
          'properties': {
            'url': {'type': 'string'},
          },
          'required': ['url'],
        },
        requiresNetwork: true,
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.high,
        networkScope: 'user-confirmed-http-navigation',
        dataSent: 'Nothing is sent by Blorple; your browser opens the '
            'address shown below.',
        deviceScope: 'external-browser',
        handler: (args) async {
          final uri = Uri.tryParse(args['url'] as String);
          if (uri == null) throw const FormatException('URL is invalid.');
          await _deviceActions.openWebUrl(uri);
          return jsonEncode({'opened': uri.toString()});
        },
      ),
    );

    // 2. System Information Tool
    registerTool(
      ToolDefinition(
        name: 'system_info',
        description:
            'Get local system details, local time, and platform parameters. Input format: {}',
        parameters: {'type': 'object', 'properties': {}},
        handler: (args) async {
          final profile = await _deviceSpecs.getHardwareProfile(refresh: true);
          final snap = await _telemetry.collect();
          String measured(double? value, String unit) => value == null
              ? 'unavailable'
              : '${value.toStringAsFixed(2)} $unit';
          return jsonEncode({
            'localDate': snap.isoDate,
            'localTime': snap.time24,
            'weekday': snap.weekday,
            'timezone': snap.timezoneName,
            'utcOffset': snap.utcOffset,
            'cpuArchitecture': profile.cpuArchitecture,
            'cpuCores': profile.cpuCores,
            'totalRam': measured(profile.totalRamGB, 'GiB'),
            'availableRam': measured(profile.availableRamGB, 'GiB'),
            'availableStorage': measured(profile.availableStorageGB, 'GiB'),
            'gpuAcceleration': profile.hasGpuAcceleration ?? 'unavailable',
            'thermalState': snap.thermalStatus,
            'batteryLevel':
                snap.batteryPct ?? profile.batteryLevel ?? 'unavailable',
            'networkTransport': snap.networkTransport,
            'strictOffline': _policy.isStrictOfflineMode,
          });
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'device_telemetry',
        description:
            'Inspect live device telemetry (date, time, timezone, RAM, storage, battery, thermal status, and network mode). Input format: {}',
        parameters: {'type': 'object', 'properties': {}},
        deviceScope: 'device-telemetry-readonly',
        handler: (args) async {
          final snap = await _telemetry.collect();
          return jsonEncode({
            ...snap.toJson(),
            'strictOffline': _policy.isStrictOfflineMode,
          });
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Web search and page reading (see lib/services/search/)
  // ---------------------------------------------------------------------------

  String _searchDisclosure() {
    final plan = searchRouter.lastPlan;
    if (plan.blockedReason != null) return plan.blockedReason!;
    final first = plan.first;
    if (first == null) {
      return 'The search query below is sent to your web search provider. '
          'It leaves this device.';
    }
    final hosts = first.provider.hostsFor(first.config);
    final host = hosts.isEmpty ? first.name : hosts.first;
    final rest = plan.providers.skip(1).map((p) => p.name).take(3).toList();
    final fallback =
        rest.isEmpty ? '' : ' If that fails it tries ${rest.join(', ')}.';
    return 'The search query below is sent to $host (${first.name}). It '
        'leaves this device.$fallback';
  }

  String? _searchHost() {
    final first = searchRouter.lastPlan.first;
    if (first == null) return null;
    final hosts = first.provider.hostsFor(first.config);
    return hosts.isEmpty ? null : hosts.first;
  }

  Future<String> _runSearch(
    Map<String, dynamic> args, {
    String? onlyProvider,
  }) async {
    final runtime = await searchRouter.configSource.load();
    final request = SearchRequest.fromToolArgs(
      args,
      defaultRegion: runtime.settings.defaultRegion,
      defaultIncludeContent: runtime.settings.fetchContentByDefault,
    );
    if (request.query.isEmpty) return 'Please specify a search query.';
    try {
      final response =
          await searchRouter.search(request, onlyProvider: onlyProvider);
      return SearchRouter.formatForModel(response, request.query);
    } on SearchUnavailableError catch (error) {
      throw StateError('Web search failed: $error');
    }
  }

  static const Map<String, dynamic> _domainListSchema = {
    'type': 'array',
    'maxItems': 10,
    'items': {'type': 'string', 'maxLength': 100},
  };

  void _registerSearchTools() {
    // The query text leaves the device and may be steered by untrusted
    // document content, so every call is shown to the user first.
    registerTool(
      ToolDefinition(
        name: 'web_search',
        description:
            'Search the live web for recent facts and news. Input format: {"query": "search query string, e.g. OpenAI GPT-4o release date"}',
        parameters: {
          'type': 'object',
          'properties': {
            'query': {
              'type': 'string',
              'description': 'The search query to look up on the internet',
              'maxLength': 400,
            },
            'max_results': {'type': 'integer', 'minimum': 1, 'maximum': 10},
            'search_depth': {
              'type': 'string',
              'enum': ['basic', 'deep'],
            },
            'include_content': {'type': 'boolean'},
            'region': {'type': 'string', 'pattern': r'^[A-Za-z]{2}$'},
            'time_range': {
              'type': 'string',
              'enum': ['day', 'week', 'month', 'year'],
            },
            'domains_allow': _domainListSchema,
            'domains_block': _domainListSchema,
          },
          'required': ['query'],
        },
        requiresNetwork: true,
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        networkScope: 'web-search-query-text',
        networkHostResolver: _searchHost,
        dataSentResolver: _searchDisclosure,
        prepare: () async {
          await searchRouter.refreshPlan();
        },
        timeout: const Duration(seconds: 90),
        handler: (args) => _runSearch(args),
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'fetch_url',
        description:
            'Read a web page as Markdown. Input: {"url": "https://example.com/a"}',
        parameters: {
          'type': 'object',
          'properties': {
            'url': {'type': 'string', 'minLength': 8, 'maxLength': 2000},
          },
          'required': ['url'],
        },
        requiresNetwork: true,
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        networkScope: 'page-reader-url',
        networkHostResolver: _readerHost,
        prepare: () async {
          await searchRouter.refreshPlan();
        },
        dataSentResolver: () {
          final host = _readerHost();
          return host == null
              ? 'The page address below is read through your page reader.'
              : 'The page address below is sent to $host, which reads the '
                  'page and returns its text.';
        },
        timeout: const Duration(seconds: 60),
        handler: (args) async {
          final uri = Uri.tryParse((args['url'] as String).trim());
          if (uri == null ||
              !(uri.scheme == 'https' || uri.scheme == 'http') ||
              uri.host.isEmpty) {
            throw const FormatException('Only http(s) web addresses work.');
          }
          try {
            final page = await searchRouter.fetchPage(uri);
            return 'Page: $uri\nRead with: ${page.extractorId}\n\n'
                '${page.markdown}';
          } on SearchUnavailableError catch (error) {
            throw StateError('Could not read the page: $error');
          }
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'wikipedia_search',
        description:
            'Search Wikipedia articles for factual background. Input: {"query": "Marie Curie", "include_content": true}',
        parameters: {
          'type': 'object',
          'properties': {
            'query': {'type': 'string', 'minLength': 1, 'maxLength': 300},
            'max_results': {'type': 'integer', 'minimum': 1, 'maximum': 10},
            'include_content': {'type': 'boolean'},
            'region': {'type': 'string', 'pattern': r'^[A-Za-z]{2}$'},
          },
          'required': ['query'],
        },
        requiresNetwork: true,
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        networkScope: 'wikipedia-query-text',
        networkHost: 'wikipedia.org',
        dataSent: 'The search text below is sent to wikipedia.org.',
        timeout: const Duration(seconds: 45),
        handler: (args) => _runSearch(args, onlyProvider: 'wikipedia'),
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'arxiv_search',
        description:
            'Search arXiv for research papers and their abstracts. Input: {"query": "retrieval augmented generation", "time_range": "year"}',
        parameters: {
          'type': 'object',
          'properties': {
            'query': {'type': 'string', 'minLength': 1, 'maxLength': 300},
            'max_results': {'type': 'integer', 'minimum': 1, 'maximum': 10},
            'time_range': {
              'type': 'string',
              'enum': ['day', 'week', 'month', 'year'],
            },
          },
          'required': ['query'],
        },
        requiresNetwork: true,
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        networkScope: 'arxiv-query-text',
        networkHost: 'export.arxiv.org',
        dataSent: 'The search text below is sent to export.arxiv.org.',
        timeout: const Duration(seconds: 45),
        handler: (args) => _runSearch(
          {...args, 'include_content': true},
          onlyProvider: 'arxiv',
        ),
      ),
    );
  }

  /// Host of the first page reader that will be tried.
  String? _readerHost() {
    final chain = searchRouter.lastReaderHosts;
    return chain.isEmpty ? null : chain.first;
  }

  void _registerConnectorTools() {
    registerTool(
      ToolDefinition(
        name: 'read_clipboard',
        description:
            'Read current text from the system clipboard while Blorple is in the foreground. Input: {}',
        parameters: {'type': 'object', 'properties': {}},
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        deviceScope: 'clipboard-read',
        handler: (args) async {
          final data = await _connectors.readClipboard();
          return jsonEncode(data);
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'list_calendar_events',
        description:
            'List upcoming events from the local Android Calendar. Input: {"start": "today", "end": "tomorrow", "limit": 10}',
        parameters: {
          'type': 'object',
          'properties': {
            'start': {'type': 'string'},
            'end': {'type': 'string'},
            'limit': {'type': 'integer', 'minimum': 1, 'maximum': 20},
          },
        },
        deviceScope: 'android-calendar:read',
        handler: (args) async {
          final now = DateTime.now();
          final rawStart = args['start'] as String?;
          final rawEnd = args['end'] as String?;
          final startDt = (rawStart != null && rawStart.trim().isNotEmpty)
              ? (NaturalDateParser.parseDateTime(rawStart, now: now) ?? now)
              : now;
          final endDt = (rawEnd != null && rawEnd.trim().isNotEmpty)
              ? (NaturalDateParser.parseDateTime(rawEnd, now: now) ??
                  startDt.add(const Duration(days: 7)))
              : startDt.add(const Duration(days: 7));
          final events = await _connectors.listCalendarEvents(
            startMs: startDt.millisecondsSinceEpoch,
            endMs: endDt.millisecondsSinceEpoch,
            limit: (args['limit'] as int?) ?? 10,
          );
          return jsonEncode({'events': events, 'count': events.length});
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'create_calendar_event',
        description:
            'Create an event on the primary local Android Calendar after confirmation. Accepts ISO or natural dates like "tomorrow at 2 PM". Input: {"title": "Team Sync", "start": "tomorrow at 2 PM", "duration_minutes": 30}',
        parameters: {
          'type': 'object',
          'properties': {
            'title': {'type': 'string', 'minLength': 1, 'maxLength': 120},
            'start': {'type': 'string', 'minLength': 1},
            'end': {'type': 'string'},
            'duration_minutes': {
              'type': 'integer',
              'minimum': 5,
              'maximum': 1440,
            },
            'location': {'type': 'string', 'maxLength': 160},
            'description': {'type': 'string', 'maxLength': 400},
          },
          'required': ['title', 'start'],
        },
        requiresConfirmation: true,
        riskLevel: ToolRiskLevel.medium,
        deviceScope: 'android-calendar:write',
        handler: (args) async {
          final now = DateTime.now();
          final startDt = NaturalDateParser.parseDateTime(
            args['start'] as String,
            now: now,
          );
          if (startDt == null) {
            throw const FormatException(
              'Could not understand start date/time.',
            );
          }
          final rawEnd = args['end'] as String?;
          final durationMin = (args['duration_minutes'] as int?) ?? 60;
          final endDt = (rawEnd != null && rawEnd.trim().isNotEmpty)
              ? (NaturalDateParser.parseDateTime(rawEnd, now: startDt) ??
                  startDt.add(Duration(minutes: durationMin)))
              : startDt.add(Duration(minutes: durationMin));
          final created = await _connectors.createCalendarEvent(
            title: args['title'] as String,
            startMs: startDt.millisecondsSinceEpoch,
            endMs: endDt.millisecondsSinceEpoch,
            location: (args['location'] as String?) ?? '',
            description: (args['description'] as String?) ?? '',
          );
          return jsonEncode(created);
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'search_contacts',
        description:
            'Search local contacts by name, phone number, or email (max 5 results). Input: {"query": "Alex"}',
        parameters: {
          'type': 'object',
          'properties': {
            'query': {'type': 'string', 'minLength': 1, 'maxLength': 80},
          },
          'required': ['query'],
        },
        deviceScope: 'android-contacts:read',
        handler: (args) async {
          final contacts =
              await _connectors.searchContacts(args['query'] as String);
          return jsonEncode({'contacts': contacts, 'count': contacts.length});
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'draft_sms',
        description:
            'Open the default SMS app with recipient and message filled in (never sends silently). Input: {"number": "+15550100", "body": "On my way"}',
        parameters: {
          'type': 'object',
          'properties': {
            'number': {
              'type': 'string',
              'pattern': r'^\+?[0-9 ()\-]{3,20}$',
            },
            'body': {'type': 'string', 'minLength': 1, 'maxLength': 500},
          },
          'required': ['number', 'body'],
        },
        requiresConfirmation: true,
        isExternalHandoff: true,
        riskLevel: ToolRiskLevel.medium,
        deviceScope: 'android-intent:sms-draft',
        dataSent:
            'The phone number and message draft are handed to your SMS app.',
        handler: (args) async {
          final ok = await _connectors.draftSms(
            number: args['number'] as String,
            body: args['body'] as String,
          );
          if (!ok) {
            throw StateError('No SMS app is available on this device.');
          }
          return jsonEncode({'draft_opened': true, 'sent': false});
        },
      ),
    );

    // Direct SMS read/send need READ_SMS/SEND_SMS, which the Google Play
    // build removes from the manifest. Drafting via the SMS app stays.
    if (!BuildConfig.isPlayBuild) {
      registerTool(
        ToolDefinition(
          name: 'read_sms',
          description:
              'Read up to 5 recent SMS messages from the local inbox (opt-in READ_SMS). Input: {"limit": 5}',
          parameters: {
            'type': 'object',
            'properties': {
              'limit': {'type': 'integer', 'minimum': 1, 'maximum': 5},
            },
          },
          requiresConfirmation: true,
          riskLevel: ToolRiskLevel.high,
          deviceScope: 'android-sms:read',
          handler: (args) async {
            final msgs = await _connectors.readRecentSms(
              limit: (args['limit'] as int?) ?? 5,
            );
            return jsonEncode({'messages': msgs, 'count': msgs.length});
          },
        ),
      );

      registerTool(
        ToolDefinition(
          name: 'send_sms',
          description:
              'Send an SMS directly after explicit user confirmation (opt-in SEND_SMS). Input: {"number": "+15550100", "body": "Running 5 mins late"}',
          parameters: {
            'type': 'object',
            'properties': {
              'number': {
                'type': 'string',
                'pattern': r'^\+?[0-9 ()\-]{3,20}$',
              },
              'body': {'type': 'string', 'minLength': 1, 'maxLength': 480},
            },
            'required': ['number', 'body'],
          },
          requiresConfirmation: true,
          isExternalHandoff: true,
          riskLevel: ToolRiskLevel.high,
          deviceScope: 'android-sms:send',
          dataSent: 'Sends an SMS message over your carrier network.',
          handler: (args) async {
            final res = await _connectors.sendDirectSms(
              number: args['number'] as String,
              body: args['body'] as String,
            );
            return jsonEncode(res);
          },
        ),
      );
    }

    registerTool(
      ToolDefinition(
        name: 'local_rag_search',
        description:
            'Search your imported offline Knowledge Base documents locally. Input: {"query": "search terms"}',
        parameters: {
          'type': 'object',
          'properties': {
            'query': {'type': 'string', 'minLength': 1, 'maxLength': 300},
          },
          'required': ['query'],
        },
        filesystemScope: 'app-private-rag-read',
        handler: (args) async {
          final query = args['query'] as String;
          if (_ragSearchHandler == null) {
            return jsonEncode({
              'results': const [],
              'note': 'No local Knowledge Base documents are indexed yet.',
            });
          }
          return _ragSearchHandler(query);
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'handoff_persona',
        description:
            'Delegate a focused subtask to a specialized local persona/assistant. Input: {"persona_id": "scheduling", "task": "Draft agenda"}',
        parameters: {
          'type': 'object',
          'properties': {
            'persona_id': {'type': 'string', 'minLength': 1, 'maxLength': 80},
            'task': {'type': 'string', 'minLength': 1, 'maxLength': 500},
          },
          'required': ['persona_id', 'task'],
        },
        deviceScope: 'local-persona-handoff',
        handler: (args) async {
          final personaId = args['persona_id'] as String;
          final task = args['task'] as String;
          if (_handoffHandler != null) {
            return _handoffHandler(personaId, task);
          }
          return jsonEncode({
            'delegated': true,
            'persona_id': personaId,
            'task': task,
          });
        },
      ),
    );

    registerTool(
      ToolDefinition(
        name: 'load_skill',
        description:
            'Load the full instructions of an enabled SKILL.md skill on demand by its skill_id. Input: {"skill_id": "webdesign"}',
        parameters: {
          'type': 'object',
          'properties': {
            'skill_id': {'type': 'string', 'minLength': 1, 'maxLength': 80},
          },
          'required': ['skill_id'],
        },
        deviceScope: 'local-skill-read',
        handler: (args) async {
          final skillId = (args['skill_id'] as String).trim();
          if (_skillLoaderHandler != null) {
            return _skillLoaderHandler(skillId);
          }
          return jsonEncode({
            'loaded': false,
            'skill_id': skillId,
            'error': 'No local skills are registered.',
          });
        },
      ),
    );
  }

  void registerTool(ToolDefinition tool) {
    _tools[tool.name] = tool;
  }

  /// Removes all dynamically registered tools matching [prefix] (e.g. `mcp__`).
  void unregisterToolsByPrefix(String prefix) {
    _tools.removeWhere((name, _) => name.startsWith(prefix));
  }

  List<ToolDefinition> getAvailableTools() {
    return _tools.values.toList();
  }

  ToolDefinition? getTool(String name) {
    return _tools[name];
  }

  /// Checks the arguments a model produced against the tool's JSON schema.
  /// Returns a message for the first problem, or null when they are valid.
  String? validateArguments(ToolDefinition tool, Map<String, dynamic> args) {
    final schema = Map<String, dynamic>.from(tool.parameters);
    schema.putIfAbsent('type', () => 'object');
    return validateAgainstSchema(args, schema);
  }

  String _compactDescription(String raw) {
    var text = raw.replaceFirst(
      RegExp(r'\s*Input(?:\s+format)?:\s*.*$', caseSensitive: false),
      '',
    );
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.length > 64) {
      text = '${text.substring(0, 61)}...';
    }
    return text;
  }

  /// The allowed tools as plain schemas, sorted deterministically by name so
  /// prompt/KV prefix caches stay warm across turns.
  List<ToolSchema> toolSchemas({Set<String>? allowedTools}) {
    final matching = _tools.values
        .where(
            (tool) => allowedTools == null || allowedTools.contains(tool.name))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return [
      for (final tool in matching)
        ToolSchema(
          name: tool.name,
          description: _compactDescription(tool.description),
          parameters: tool.parameters,
        ),
    ];
  }

  double _evaluateBasicExpression(String expression) {
    return SafeMathExpression().evaluate(expression);
  }

  /// System instruction block to give models capability to call registered tools.
  /// Sorted deterministically by tool name for prompt-prefix stability.
  String getToolSystemInstructions({Set<String>? allowedTools}) {
    final exposed = _tools.values
        .where(
            (tool) => allowedTools == null || allowedTools.contains(tool.name))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final buffer = StringBuffer();
    buffer.writeln('### TOOLS');
    buffer.writeln(
      'Only for a requested action or live data, output ONLY JSON: '
      '{"tool":"NAME","arguments":{...}}. Otherwise just answer.',
    );
    var includesWebSearch = false;
    for (final tool in exposed) {
      if (tool.name == 'web_search' || tool.name == 'fetch_url') {
        includesWebSearch = true;
      }
      final props = tool.parameters['properties'] as Map?;
      final required = (tool.parameters['required'] as List? ?? const [])
          .whereType<String>()
          .toSet();
      // Required parameters plus the first few optional ones keep the
      // prompt small for on-device models; structured runtimes still get
      // the full schema from toolSchemas().
      final keys = props?.keys.whereType<String>().toList() ?? const <String>[];
      final optional = keys.where((k) => !required.contains(k)).take(2);
      final paramList = [
        for (final k in keys)
          if (required.contains(k)) '$k*' else if (optional.contains(k)) k,
      ].join(', ');
      buffer.writeln(
        '- ${tool.name}($paramList): ${_compactDescription(tool.description)}',
      );
    }
    if (includesWebSearch) {
      buffer.writeln(
        'Cite ONLY returned tool URLs as [Title](URL); say if unanswered.',
      );
    }
    buffer.writeln('### END TOOLS');
    return buffer.toString();
  }

  Map<String, String>? parseToolCall(String text) {
    final calls = parseToolCalls(text);
    if (calls.isEmpty) return null;
    return {
      'name': calls.first.name,
      'args': jsonEncode(calls.first.arguments),
    };
  }

  String _stripThinkingBlocks(String text) {
    return text.replaceAll(
      RegExp(
        r'<(think|thought|thinking)>[\s\S]*?</\1>',
        caseSensitive: false,
      ),
      ' ',
    );
  }

  bool _isInsideToolCallTag(String text, int index) {
    final open = text.lastIndexOf('<tool_call>', index);
    if (open < 0) return false;
    final close = text.lastIndexOf('</tool_call>', index);
    return close < open;
  }

  Map<String, dynamic>? _extractArgumentsMap(dynamic raw) {
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final parsed = jsonDecode(raw);
        if (parsed is Map) {
          return Map<String, dynamic>.from(parsed);
        }
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  /// Some small models (Gemma 4 through LiteRT-LM) end a turn with the tool
  /// call still inside their reasoning. Returns that text when the turn has no
  /// answer at all and a JSON object is the very last thing the model wrote.
  String? _objectEndingThought(String text) {
    if (_stripThinkingBlocks(text).trim().isNotEmpty) return null;
    final blocks = RegExp(
      r'<(think|thought|thinking)>([\s\S]*?)</\1>',
      caseSensitive: false,
    ).allMatches(text);
    if (blocks.isEmpty) return null;
    var thought = blocks.last.group(2)!.trim();
    if (thought.endsWith('```')) {
      thought = thought.substring(0, thought.length - 3).trimRight();
    }
    if (!thought.endsWith('}')) return null;
    for (var start = thought.indexOf('{');
        start >= 0;
        start = thought.indexOf('{', start + 1)) {
      if (_findJsonObjectEnd(thought, start) == thought.length - 1) {
        return thought.substring(start);
      }
    }
    return null;
  }

  List<ParsedToolCall> parseToolCalls(String text) {
    final ending = _objectEndingThought(text);
    if (ending != null) {
      return parseToolCalls(ending)
          .where((call) => _tools.containsKey(call.name))
          .toList();
    }
    final cleaned = _stripThinkingBlocks(text);
    final calls = <ParsedToolCall>[];
    var start = cleaned.indexOf('{');
    while (start >= 0) {
      final end = _findJsonObjectEnd(cleaned, start);
      if (end < 0) break;
      try {
        final decoded = jsonDecode(cleaned.substring(start, end + 1));
        if (decoded is Map<String, dynamic>) {
          // Support OpenAI-style {"function": {"name": "...", "arguments": ...}}
          final fnObj = decoded['function'] is Map
              ? Map<String, dynamic>.from(decoded['function'] as Map)
              : null;
          final source = fnObj ?? decoded;

          final canonicalName = source['tool'];
          final hermesName = source['name'];
          String? matchedName;
          if (canonicalName is String && canonicalName.isNotEmpty) {
            matchedName = canonicalName;
          } else if (hermesName is String &&
              hermesName.isNotEmpty &&
              (_tools.containsKey(hermesName) ||
                  _isInsideToolCallTag(cleaned, start))) {
            matchedName = hermesName;
          }

          if (matchedName != null) {
            final hasArgsKey = source.containsKey('arguments') ||
                source.containsKey('parameters');
            final rawArgs = source.containsKey('arguments')
                ? source['arguments']
                : source['parameters'];
            var argsMap = _extractArgumentsMap(rawArgs);

            // Allow zero-argument registered tools (e.g. device_telemetry,
            // system_info, read_clipboard) when the model omits "arguments".
            if (argsMap == null && !hasArgsKey) {
              final toolDef = _tools[matchedName];
              final req = (toolDef?.parameters['required'] as List? ?? const [])
                  .whereType<String>()
                  .toList();
              if (toolDef != null && req.isEmpty) {
                argsMap = const <String, dynamic>{};
              }
            }

            if (argsMap != null) {
              final rawId = decoded['id'];
              calls.add(
                ParsedToolCall(
                  id: rawId is String && rawId.isNotEmpty
                      ? rawId
                      : 'call_${DateTime.now().microsecondsSinceEpoch}_${calls.length}',
                  name: matchedName,
                  arguments: argsMap,
                ),
              );
            }
          }
        }
      } on FormatException {
        // Non-tool JSON fragments are ignored.
      }
      start = cleaned.indexOf('{', end + 1);
    }
    if (calls.isNotEmpty) return calls;

    // JSON arguments always contain double quotes, so the attribute is either
    // single-quoted or double-quoted with HTML entities.
    final legacy = RegExp(
      r'''<tool_call\s+name="([^"]+)"\s+args=\s*(?:'([^']*)'|"([^"]*)")\s*/>''',
    );
    for (final match in legacy.allMatches(cleaned)) {
      try {
        final rawArguments = match.group(2) ?? match.group(3) ?? '';
        final arguments = jsonDecode(_decodeHtmlEntities(rawArguments));
        if (arguments is Map) {
          calls.add(
            ParsedToolCall(
              id: 'legacy_${DateTime.now().microsecondsSinceEpoch}_${calls.length}',
              name: match.group(1) ?? '',
              arguments: Map<String, dynamic>.from(arguments),
            ),
          );
        }
      } on FormatException {
        // Malformed compatibility calls are rejected by returning no call.
      }
    }
    return calls;
  }

  /// Coerces common small-model formatting quirks (e.g. `"300"` or `300.0` for
  /// integer fields, `minutes` alias on `set_timer`, `start_iso`/`date` alias
  /// on `create_calendar_event`) without weakening security checks.
  Map<String, dynamic> _normalizeArguments(
    ToolDefinition tool,
    Map<String, dynamic> rawArgs,
  ) {
    final normalized = Map<String, dynamic>.from(rawArgs);

    // Tool-specific friendly parameter aliases.
    if (tool.name == IntentToolCatalog.setTimer &&
        !normalized.containsKey('seconds') &&
        normalized.containsKey('minutes')) {
      final rawMinutes = normalized.remove('minutes');
      final mins = rawMinutes is num
          ? rawMinutes.toDouble()
          : double.tryParse(rawMinutes?.toString() ?? '');
      if (mins != null) {
        normalized['seconds'] = (mins * 60).round();
      }
    }
    if (tool.name == 'create_calendar_event' &&
        !normalized.containsKey('start')) {
      if (normalized.containsKey('start_iso')) {
        normalized['start'] = normalized.remove('start_iso');
      } else if (normalized.containsKey('date')) {
        normalized['start'] = normalized.remove('date');
      }
    }

    final props = tool.parameters['properties'];
    if (props is! Map) return normalized;

    for (final entry in props.entries) {
      final key = entry.key;
      final prop = entry.value;
      if (key is! String || prop is! Map || !normalized.containsKey(key)) {
        continue;
      }
      final val = normalized[key];
      final expectedType = prop['type'];
      if (expectedType == 'integer') {
        if (val is double && val.isFinite && val == val.roundToDouble()) {
          normalized[key] = val.round();
        } else if (val is String) {
          final parsedInt = int.tryParse(val.trim());
          if (parsedInt != null) {
            normalized[key] = parsedInt;
          } else {
            final parsedDouble = double.tryParse(val.trim());
            if (parsedDouble != null &&
                parsedDouble.isFinite &&
                parsedDouble == parsedDouble.roundToDouble()) {
              normalized[key] = parsedDouble.round();
            }
          }
        }
      } else if (expectedType == 'number' && val is String) {
        final parsed = double.tryParse(val.trim());
        if (parsed != null && parsed.isFinite) {
          normalized[key] = parsed;
        }
      } else if (expectedType == 'boolean' && val is String) {
        final lower = val.trim().toLowerCase();
        if (lower == 'true') {
          normalized[key] = true;
        } else if (lower == 'false') {
          normalized[key] = false;
        }
      }
    }
    return normalized;
  }

  Future<ToolExecutionResult> execute(
    ParsedToolCall call, {
    Set<String>? allowedTools,
    Future<bool> Function(ToolDefinition tool, ParsedToolCall call)? confirm,
    ToolExecutionPolicy Function(ToolDefinition tool)? policyResolver,
  }) async {
    final stopwatch = Stopwatch()..start();
    if (allowedTools != null && !allowedTools.contains(call.name)) {
      return ToolExecutionResult(
        call: call,
        success: false,
        blockedByPolicy: true,
        error: 'Tool is not enabled for this request: ${call.name}',
        durationMs: stopwatch.elapsedMilliseconds,
      );
    }
    final tool = getTool(call.name);
    if (tool == null) {
      return ToolExecutionResult(
        call: call,
        success: false,
        error: 'Unknown tool: ${call.name}',
        durationMs: stopwatch.elapsedMilliseconds,
      );
    }
    final normalizedArgs = _normalizeArguments(tool, call.arguments);
    final normalizedCall = ParsedToolCall(
      id: call.id,
      name: call.name,
      arguments: normalizedArgs,
    );
    final validation = validateArguments(tool, normalizedCall.arguments);
    if (validation != null) {
      return ToolExecutionResult(
        call: normalizedCall,
        success: false,
        error: 'Tool validation failed: $validation',
        durationMs: stopwatch.elapsedMilliseconds,
      );
    }
    final effectivePolicy = policyResolver?.call(tool);
    if (effectivePolicy == ToolExecutionPolicy.disabled) {
      return ToolExecutionResult(
        call: normalizedCall,
        success: false,
        blockedByPolicy: true,
        error: 'Tool is disabled in Connectors: ${tool.name}',
        durationMs: stopwatch.elapsedMilliseconds,
      );
    }

    if (tool.prepare != null && !_policy.isStrictOfflineMode) {
      try {
        await tool.prepare!();
      } catch (_) {
        // Disclosure text falls back to its generic wording.
      }
    }
    final networkHost = tool.networkHost;
    if (_policy.isStrictOfflineMode) {
      if (tool.requiresNetwork &&
          networkHost != null &&
          !_policy.isLoopback(Uri.parse('https://$networkHost'))) {
        return ToolExecutionResult(
          call: normalizedCall,
          success: false,
          blockedByPolicy: true,
          error: 'Blocked by Strict Offline Mode: ${tool.name} needs '
              '$networkHost and nothing was sent.',
          durationMs: stopwatch.elapsedMilliseconds,
        );
      }
      if (tool.requiresNetwork || tool.isExternalHandoff) {
        return ToolExecutionResult(
          call: normalizedCall,
          success: false,
          blockedByPolicy: true,
          error:
              'Blocked by Strict Offline Mode: ${tool.name} cannot leave the app sandbox.',
          durationMs: stopwatch.elapsedMilliseconds,
        );
      }
    }

    final needsConfirmation = effectivePolicy != null
        ? (effectivePolicy == ToolExecutionPolicy.askBeforeRunning ||
            tool.riskLevel == ToolRiskLevel.high)
        : tool.requiresConfirmation;
    if (needsConfirmation) {
      final approved = confirm != null && await confirm(tool, normalizedCall);
      if (!approved) {
        return ToolExecutionResult(
          call: normalizedCall,
          success: false,
          error: 'Tool execution was not confirmed by the user.',
          durationMs: stopwatch.elapsedMilliseconds,
        );
      }
    }
    try {
      final out =
          await tool.handler(normalizedCall.arguments).timeout(tool.timeout);
      return ToolExecutionResult(
        call: normalizedCall,
        success: true,
        output: out,
        durationMs: stopwatch.elapsedMilliseconds,
      );
    } catch (error) {
      return ToolExecutionResult(
        call: normalizedCall,
        success: false,
        error: error.toString(),
        durationMs: stopwatch.elapsedMilliseconds,
      );
    }
  }

  String _decodeHtmlEntities(String value) => value
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');

  int _findJsonObjectEnd(String text, int start) {
    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var index = start; index < text.length; index++) {
      final character = text[index];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (character == r'\') {
        escaped = true;
        continue;
      }
      if (character == '"') inString = !inString;
      if (inString) continue;
      if (character == '{') depth++;
      if (character == '}') depth--;
      if (depth == 0) return index;
    }
    return -1;
  }
}
