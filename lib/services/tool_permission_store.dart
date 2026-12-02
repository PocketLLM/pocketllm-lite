import '../core/constants/app_constants.dart';
import 'intent_action_service.dart';
import 'local_app_connector_service.dart';
import 'storage_service.dart';

enum ToolExecutionPolicy {
  autoRun,
  askBeforeRunning,
  disabled,
}

enum ToolCategory {
  contextAndDevice,
  productivityAndKnowledge,
  agentsAndAutomation,
  externalAndLan,
}

enum ToolNetworkBadge {
  offline,
  lan,
  internet,
  handoff,
}

class ToolCatalogEntry {
  final String id;
  final String title;
  final String description;
  final ToolCategory category;
  final ToolNetworkBadge networkBadge;
  final ToolExecutionPolicy defaultPolicy;
  final bool defaultEnabled;
  final String? connectorId;
  final bool requiresInternet;

  const ToolCatalogEntry({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.networkBadge,
    required this.defaultPolicy,
    required this.defaultEnabled,
    this.connectorId,
    this.requiresInternet = false,
  });
}

class ToolCatalog {
  ToolCatalog._();

  static const entries = <ToolCatalogEntry>[
    ToolCatalogEntry(
      id: 'device_telemetry',
      title: 'Device Telemetry & Clock',
      description: 'Read live date, time, battery, RAM, storage, and thermals.',
      category: ToolCategory.contextAndDevice,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.autoRun,
      defaultEnabled: true,
    ),
    ToolCatalogEntry(
      id: 'system_info',
      title: 'System Hardware Info',
      description: 'Inspect CPU cores, architecture, memory, and local clock.',
      category: ToolCategory.contextAndDevice,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.autoRun,
      defaultEnabled: true,
    ),
    ToolCatalogEntry(
      id: 'clipboard',
      title: 'Copy to Clipboard',
      description: 'Copy text to the system clipboard after confirmation.',
      category: ToolCategory.contextAndDevice,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: true,
    ),
    ToolCatalogEntry(
      id: 'read_clipboard',
      title: 'Read Clipboard (Foreground)',
      description: 'Read current clipboard text while Blorple is open.',
      category: ToolCategory.contextAndDevice,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: false,
    ),
    ToolCatalogEntry(
      id: 'calculator',
      title: 'Calculator',
      description:
          'Evaluate math expressions locally with zero network access.',
      category: ToolCategory.productivityAndKnowledge,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.autoRun,
      defaultEnabled: true,
    ),
    ToolCatalogEntry(
      id: 'notes',
      title: 'Local Notes',
      description:
          'Save persistent notes inside encrypted app-private storage.',
      category: ToolCategory.productivityAndKnowledge,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: true,
    ),
    ToolCatalogEntry(
      id: 'reminders',
      title: 'Local Reminders',
      description: 'Schedule offline notifications on this device.',
      category: ToolCategory.productivityAndKnowledge,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: true,
      connectorId: AppConnectorId.notifications,
    ),
    ToolCatalogEntry(
      id: 'local_rag_search',
      title: 'Knowledge Base (Local RAG)',
      description:
          'Search imported PDF, TXT, Markdown, and CSV documents locally.',
      category: ToolCategory.productivityAndKnowledge,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.autoRun,
      defaultEnabled: true,
    ),
    ToolCatalogEntry(
      id: 'list_calendar_events',
      title: 'Calendar Read',
      description: 'Query upcoming events from your Android Calendar.',
      category: ToolCategory.productivityAndKnowledge,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.autoRun,
      defaultEnabled: true,
      connectorId: AppConnectorId.calendar,
    ),
    ToolCatalogEntry(
      id: 'create_calendar_event',
      title: 'Calendar Create Event',
      description: 'Add a calendar event on your primary local calendar.',
      category: ToolCategory.productivityAndKnowledge,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: true,
      connectorId: AppConnectorId.calendar,
    ),
    ToolCatalogEntry(
      id: 'search_contacts',
      title: 'Contacts Lookup',
      description: 'Find up to 5 matching contacts locally by name or number.',
      category: ToolCategory.productivityAndKnowledge,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.autoRun,
      defaultEnabled: true,
      connectorId: AppConnectorId.contacts,
    ),
    ToolCatalogEntry(
      id: 'handoff_persona',
      title: 'Persona / Agent Handoff',
      description: 'Delegate a focused subtask to another local AI persona.',
      category: ToolCategory.agentsAndAutomation,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.autoRun,
      defaultEnabled: true,
    ),
    ToolCatalogEntry(
      id: 'load_skill',
      title: 'On-Demand Skills (SKILL.md)',
      description:
          'Load full SKILL.md instructions only when a task matches a skill.',
      category: ToolCategory.agentsAndAutomation,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.autoRun,
      defaultEnabled: true,
    ),
    ToolCatalogEntry(
      id: IntentToolCatalog.setTimer,
      title: 'Set a timer',
      description: 'Open the clock app with a timer ready to start.',
      category: ToolCategory.agentsAndAutomation,
      networkBadge: ToolNetworkBadge.handoff,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: false,
      connectorId: AppConnectorId.clock,
    ),
    ToolCatalogEntry(
      id: IntentToolCatalog.setAlarm,
      title: 'Set an alarm',
      description: 'Open the clock app with an alarm ready to save.',
      category: ToolCategory.agentsAndAutomation,
      networkBadge: ToolNetworkBadge.handoff,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: false,
      connectorId: AppConnectorId.clock,
    ),
    ToolCatalogEntry(
      id: 'draft_sms',
      title: 'Draft SMS (Zero Permissions)',
      description:
          'Open your default SMS app with recipient and message filled.',
      category: ToolCategory.agentsAndAutomation,
      networkBadge: ToolNetworkBadge.handoff,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: true,
      connectorId: AppConnectorId.sms,
    ),
    ToolCatalogEntry(
      id: 'read_sms',
      title: 'Read Recent SMS (Opt-In)',
      description: 'Read top 5 recent inbox SMS locally (requires READ_SMS).',
      category: ToolCategory.agentsAndAutomation,
      networkBadge: ToolNetworkBadge.offline,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: false,
      connectorId: AppConnectorId.sms,
    ),
    ToolCatalogEntry(
      id: 'send_sms',
      title: 'Direct Send SMS (Opt-In)',
      description:
          'Send SMS directly after inline confirmation (requires SEND_SMS).',
      category: ToolCategory.agentsAndAutomation,
      networkBadge: ToolNetworkBadge.handoff,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: false,
      connectorId: AppConnectorId.sms,
    ),
    ToolCatalogEntry(
      id: 'draft_email',
      title: 'Draft Email',
      description:
          'Open your email composer with recipient, subject, and body.',
      category: ToolCategory.externalAndLan,
      networkBadge: ToolNetworkBadge.handoff,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: true,
      connectorId: AppConnectorId.email,
    ),
    ToolCatalogEntry(
      id: IntentToolCatalog.searchMaps,
      title: 'Search maps',
      description: 'Open your maps app searching for a place.',
      category: ToolCategory.externalAndLan,
      networkBadge: ToolNetworkBadge.handoff,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: false,
      connectorId: AppConnectorId.maps,
    ),
    ToolCatalogEntry(
      id: IntentToolCatalog.dialNumber,
      title: 'Dial a number',
      description:
          'Open the phone dialer with a number typed in. It never places the call.',
      category: ToolCategory.externalAndLan,
      networkBadge: ToolNetworkBadge.handoff,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: false,
      connectorId: AppConnectorId.phone,
    ),
    ToolCatalogEntry(
      id: 'open_url',
      title: 'Open Web URL',
      description: 'Open an HTTP/HTTPS address in your system browser.',
      category: ToolCategory.externalAndLan,
      networkBadge: ToolNetworkBadge.internet,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: true,
      requiresInternet: true,
    ),
    ToolCatalogEntry(
      id: 'web_search',
      title: 'Web Search',
      description: 'Search the live internet. Works with no key (DuckDuckGo, '
          'Wikipedia) and uses your own keys or server when you add them in '
          'Settings › Connectors.',
      category: ToolCategory.externalAndLan,
      networkBadge: ToolNetworkBadge.internet,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: true,
      requiresInternet: true,
    ),
    ToolCatalogEntry(
      id: 'fetch_url',
      title: 'Read Web Page',
      description: 'Read a web page as clean text through your page reader '
          '(Crawl4AI, Jina Reader, TinyFish or Browserbase).',
      category: ToolCategory.externalAndLan,
      networkBadge: ToolNetworkBadge.internet,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: true,
      requiresInternet: true,
    ),
    ToolCatalogEntry(
      id: 'wikipedia_search',
      title: 'Wikipedia Search',
      description: 'Look up Wikipedia articles for factual background.',
      category: ToolCategory.externalAndLan,
      networkBadge: ToolNetworkBadge.internet,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: false,
      requiresInternet: true,
    ),
    ToolCatalogEntry(
      id: 'arxiv_search',
      title: 'arXiv Paper Search',
      description: 'Find research papers and their abstracts on arXiv.',
      category: ToolCategory.externalAndLan,
      networkBadge: ToolNetworkBadge.internet,
      defaultPolicy: ToolExecutionPolicy.askBeforeRunning,
      defaultEnabled: false,
      requiresInternet: true,
    ),
  ];

  static final Map<String, ToolCatalogEntry> byId = {
    for (final entry in entries) entry.id: entry,
  };
}

class AppCapabilityKeys {
  AppCapabilityKeys._();

  static const calendarRead = 'calendar_read';
  static const calendarWrite = 'calendar_write';
  static const smsDraft = 'sms_draft';
  static const smsRead = 'sms_read';
  static const smsSend = 'sms_send';
  static const clockAlarm = 'clock_alarm';
  static const clockTimer = 'clock_timer';
  static const contactsRead = 'contacts_read';
  static const emailDraft = 'email_draft';
  static const mapsSearch = 'maps_search';
  static const phoneDial = 'phone_dial';
  static const notificationsSchedule = 'notifications_schedule';
}

/// Persists per-tool policies, persona access scoping, always-on runtime
/// telemetry preference, and per-app connector capabilities.
class ToolPermissionStore {
  ToolPermissionStore(this._storage);

  static const settingKey = 'tool_permissions';

  final StorageService _storage;

  Map<String, bool> _readLegacy() {
    final raw = _storage.getSetting(settingKey);
    if (raw is! Map) return {};
    return {
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is bool)
          entry.key as String: entry.value as bool,
    };
  }

  Map<String, dynamic> _readConfig() {
    final raw = _storage.getSetting(AppConstants.toolConfigKey);
    if (raw is! Map) return {};
    return Map<String, dynamic>.from(raw);
  }

  Map<String, bool> _readAppCaps() {
    final raw = _storage.getSetting(AppConstants.appConnectorCapsKey);
    if (raw is! Map) return {};
    return {
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is bool)
          entry.key as String: entry.value as bool,
    };
  }

  bool get isRuntimeContextEnabled {
    final raw = _storage.getSetting(
      AppConstants.runtimeContextEnabledKey,
      defaultValue: true,
    );
    return raw is bool ? raw : true;
  }

  Future<void> setRuntimeContextEnabled(bool enabled) async {
    await _storage.saveSetting(AppConstants.runtimeContextEnabledKey, enabled);
  }

  bool isEnabled(String tool) => _readLegacy()[tool] ?? false;

  Future<void> setEnabled(String tool, bool enabled) async {
    if (!IntentToolCatalog.names.contains(tool)) {
      throw ArgumentError('Unknown optional tool: $tool');
    }
    final next = _readLegacy()..[tool] = enabled;
    await _storage.saveSetting(settingKey, next);
    await setToolEnabled(tool, enabled);
  }

  /// The optional intent tools the model may be offered right now.
  Set<String> enabledIntentTools() => {
        for (final name in IntentToolCatalog.names)
          if (isEnabled(name)) name,
      };

  bool isToolEnabled(String toolId) {
    if (IntentToolCatalog.names.contains(toolId)) {
      final legacy = _readLegacy();
      if (legacy.containsKey(toolId)) return legacy[toolId]!;
    }
    final cfg = _readConfig()[toolId];
    if (cfg is Map && cfg['enabled'] is bool) {
      return cfg['enabled'] as bool;
    }
    if (toolId.startsWith('mcp__')) return true;
    return ToolCatalog.byId[toolId]?.defaultEnabled ?? false;
  }

  Future<void> setToolEnabled(String toolId, bool enabled) async {
    final config = _readConfig();
    final existing = config[toolId] is Map
        ? Map<String, dynamic>.from(config[toolId] as Map)
        : <String, dynamic>{};
    existing['enabled'] = enabled;
    if (!enabled && existing['policy'] == ToolExecutionPolicy.disabled.name) {
      existing['policy'] = (ToolCatalog.byId[toolId]?.defaultPolicy ??
              ToolExecutionPolicy.askBeforeRunning)
          .name;
    }
    config[toolId] = existing;
    await _storage.saveSetting(AppConstants.toolConfigKey, config);

    if (IntentToolCatalog.names.contains(toolId)) {
      final legacy = _readLegacy()..[toolId] = enabled;
      await _storage.saveSetting(settingKey, legacy);
    }
  }

  ToolExecutionPolicy policyFor(String toolId) {
    if (!isToolEnabled(toolId)) return ToolExecutionPolicy.disabled;
    final cfg = _readConfig()[toolId];
    if (cfg is Map && cfg['policy'] is String) {
      final raw = cfg['policy'] as String;
      for (final p in ToolExecutionPolicy.values) {
        if (p.name == raw) return p;
      }
    }
    return ToolCatalog.byId[toolId]?.defaultPolicy ??
        ToolExecutionPolicy.askBeforeRunning;
  }

  Future<void> setPolicyFor(String toolId, ToolExecutionPolicy policy) async {
    final config = _readConfig();
    final existing = config[toolId] is Map
        ? Map<String, dynamic>.from(config[toolId] as Map)
        : <String, dynamic>{};
    existing['policy'] = policy.name;
    existing['enabled'] = policy != ToolExecutionPolicy.disabled;
    config[toolId] = existing;
    await _storage.saveSetting(AppConstants.toolConfigKey, config);

    if (IntentToolCatalog.names.contains(toolId)) {
      final legacy = _readLegacy()
        ..[toolId] = policy != ToolExecutionPolicy.disabled;
      await _storage.saveSetting(settingKey, legacy);
    }
  }

  /// Empty set means all personas may use this tool.
  Set<String> allowedPersonasFor(String toolId) {
    final cfg = _readConfig()[toolId];
    if (cfg is Map && cfg['personas'] is List) {
      return {
        for (final p in cfg['personas'] as List)
          if (p is String && p.trim().isNotEmpty) p,
      };
    }
    return const {};
  }

  Future<void> setAllowedPersonasFor(
    String toolId,
    Set<String> personaIds,
  ) async {
    final config = _readConfig();
    final existing = config[toolId] is Map
        ? Map<String, dynamic>.from(config[toolId] as Map)
        : <String, dynamic>{};
    existing['personas'] = personaIds.toList(growable: false);
    config[toolId] = existing;
    await _storage.saveSetting(AppConstants.toolConfigKey, config);
  }

  bool isPersonaAllowed(String toolId, String? personaId) {
    final scoped = allowedPersonasFor(toolId);
    if (scoped.isEmpty || personaId == null || personaId.isEmpty) return true;
    return scoped.contains(personaId);
  }

  bool isAppCapabilityEnabled(String capKey, {bool defaultValue = false}) {
    return _readAppCaps()[capKey] ?? defaultValue;
  }

  Future<void> setAppCapabilityEnabled(String capKey, bool enabled) async {
    final caps = _readAppCaps()..[capKey] = enabled;
    await _storage.saveSetting(AppConstants.appConnectorCapsKey, caps);

    // Keep linked tool entries synchronized with granular app capabilities.
    switch (capKey) {
      case AppCapabilityKeys.calendarRead:
        await setToolEnabled('list_calendar_events', enabled);
      case AppCapabilityKeys.calendarWrite:
        await setToolEnabled('create_calendar_event', enabled);
      case AppCapabilityKeys.smsDraft:
        await setToolEnabled('draft_sms', enabled);
      case AppCapabilityKeys.smsRead:
        await setToolEnabled('read_sms', enabled);
      case AppCapabilityKeys.smsSend:
        await setToolEnabled('send_sms', enabled);
      case AppCapabilityKeys.clockAlarm:
        await setToolEnabled(IntentToolCatalog.setAlarm, enabled);
      case AppCapabilityKeys.clockTimer:
        await setToolEnabled(IntentToolCatalog.setTimer, enabled);
      case AppCapabilityKeys.contactsRead:
        await setToolEnabled('search_contacts', enabled);
      case AppCapabilityKeys.emailDraft:
        await setToolEnabled('draft_email', enabled);
      case AppCapabilityKeys.mapsSearch:
        await setToolEnabled(IntentToolCatalog.searchMaps, enabled);
      case AppCapabilityKeys.phoneDial:
        await setToolEnabled(IntentToolCatalog.dialNumber, enabled);
      case AppCapabilityKeys.notificationsSchedule:
        await setToolEnabled('reminders', enabled);
    }
  }

  /// Tools switched on by the composer's web search toggle.
  static const Set<String> webSearchToolIds = {'web_search', 'fetch_url'};

  /// Resolves the exact set of tool IDs exposed to the model for this turn:
  /// enabled in Settings AND allowed for the active persona AND permitted
  /// under Strict Offline Mode.
  Set<String> allowedToolsForTurn({
    required String? personaId,
    required bool toolsEnabled,
    required bool webSearchEnabled,
    required bool strictOffline,
    Iterable<String> dynamicNetworkToolIds = const [],
  }) {
    final allowed = <String>{};
    if (webSearchEnabled && !strictOffline) {
      // The web toggle brings search and the page reader that goes with it.
      for (final id in webSearchToolIds) {
        if (isToolEnabled(id) &&
            policyFor(id) != ToolExecutionPolicy.disabled &&
            isPersonaAllowed(id, personaId)) {
          allowed.add(id);
        }
      }
    }
    if (!toolsEnabled) return allowed;

    for (final entry in ToolCatalog.entries) {
      if (webSearchToolIds.contains(entry.id)) continue;
      if (!isToolEnabled(entry.id)) continue;
      if (policyFor(entry.id) == ToolExecutionPolicy.disabled) continue;
      if (!isPersonaAllowed(entry.id, personaId)) continue;
      if (strictOffline && entry.requiresInternet) continue;
      allowed.add(entry.id);
    }
    if (!strictOffline) {
      for (final id in dynamicNetworkToolIds) {
        if (!isToolEnabled(id)) continue;
        if (policyFor(id) == ToolExecutionPolicy.disabled) continue;
        if (!isPersonaAllowed(id, personaId)) continue;
        allowed.add(id);
      }
    }
    return allowed;
  }

  int activeToolCount({bool strictOffline = false}) {
    var count = 0;
    for (final entry in ToolCatalog.entries) {
      if (!isToolEnabled(entry.id)) continue;
      if (policyFor(entry.id) == ToolExecutionPolicy.disabled) continue;
      if (strictOffline && entry.requiresInternet) continue;
      count++;
    }
    return count;
  }
}
