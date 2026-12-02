import 'dart:convert';

import '../../../../services/local_app_connector_service.dart';

enum ToolCallStatus {
  running,
  awaitingConfirmation,
  success,
  failed,
  blocked,
  cancelled,
}

class ToolCallRecord {
  final String id;
  final String toolName;
  final String? connectorId;
  final String? packageName;
  final String? appName;
  final String humanSummary;
  final ToolCallStatus status;
  final Map<String, dynamic> arguments;
  final String? outputSummary;
  final String? rawOutput;
  final String? error;
  final int? durationMs;
  final String? targetPersonaId;
  final String? targetAvatarSeed;

  const ToolCallRecord({
    required this.id,
    required this.toolName,
    this.connectorId,
    this.packageName,
    this.appName,
    required this.humanSummary,
    required this.status,
    this.arguments = const {},
    this.outputSummary,
    this.rawOutput,
    this.error,
    this.durationMs,
    this.targetPersonaId,
    this.targetAvatarSeed,
  });

  bool get isDone =>
      status == ToolCallStatus.success ||
      status == ToolCallStatus.failed ||
      status == ToolCallStatus.blocked ||
      status == ToolCallStatus.cancelled;

  bool get isError =>
      status == ToolCallStatus.failed ||
      status == ToolCallStatus.blocked ||
      status == ToolCallStatus.cancelled;

  String get subtitle {
    if (appName != null && appName!.trim().isNotEmpty) return appName!.trim();
    return defaultFamilyLabel(toolName);
  }

  ToolCallRecord copyWith({
    String? connectorId,
    String? packageName,
    String? appName,
    String? humanSummary,
    ToolCallStatus? status,
    Map<String, dynamic>? arguments,
    String? outputSummary,
    String? rawOutput,
    String? error,
    int? durationMs,
    String? targetPersonaId,
    String? targetAvatarSeed,
  }) {
    return ToolCallRecord(
      id: id,
      toolName: toolName,
      connectorId: connectorId ?? this.connectorId,
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      humanSummary: humanSummary ?? this.humanSummary,
      status: status ?? this.status,
      arguments: arguments ?? this.arguments,
      outputSummary: outputSummary ?? this.outputSummary,
      rawOutput: rawOutput ?? this.rawOutput,
      error: error ?? this.error,
      durationMs: durationMs ?? this.durationMs,
      targetPersonaId: targetPersonaId ?? this.targetPersonaId,
      targetAvatarSeed: targetAvatarSeed ?? this.targetAvatarSeed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'toolName': toolName,
        if (connectorId != null) 'connectorId': connectorId,
        if (packageName != null) 'packageName': packageName,
        if (appName != null) 'appName': appName,
        'humanSummary': humanSummary,
        'status': status.name,
        'arguments': arguments,
        if (outputSummary != null) 'outputSummary': outputSummary,
        if (rawOutput != null) 'rawOutput': rawOutput,
        if (error != null) 'error': error,
        if (durationMs != null) 'durationMs': durationMs,
        if (targetPersonaId != null) 'targetPersonaId': targetPersonaId,
        if (targetAvatarSeed != null) 'targetAvatarSeed': targetAvatarSeed,
      };

  String encode() => jsonEncode(toJson());

  static ToolCallRecord? tryDecode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      final id = map['id'] as String?;
      final toolName = map['toolName'] as String?;
      final humanSummary = map['humanSummary'] as String?;
      if (id == null || toolName == null || humanSummary == null) return null;
      final rawStatus = map['status'] as String?;
      final status = ToolCallStatus.values.firstWhere(
        (s) => s.name == rawStatus,
        orElse: () => ToolCallStatus.success,
      );
      final rawArgs = map['arguments'];
      return ToolCallRecord(
        id: id,
        toolName: toolName,
        connectorId: map['connectorId'] as String?,
        packageName: map['packageName'] as String?,
        appName: map['appName'] as String?,
        humanSummary: humanSummary,
        status: status,
        arguments:
            rawArgs is Map ? Map<String, dynamic>.from(rawArgs) : const {},
        outputSummary: map['outputSummary'] as String?,
        rawOutput: map['rawOutput'] as String?,
        error: map['error'] as String?,
        durationMs: (map['durationMs'] as num?)?.toInt(),
        targetPersonaId: map['targetPersonaId'] as String?,
        targetAvatarSeed: map['targetAvatarSeed'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  static String defaultFamilyLabel(String toolName) {
    switch (toolName) {
      case 'device_telemetry':
      case 'system_info':
        return 'Device Info';
      case 'calculator':
        return 'Calculator';
      case 'clipboard':
      case 'read_clipboard':
        return 'Clipboard';
      case 'notes':
        return 'Notes';
      case 'reminders':
        return 'Reminders';
      case 'local_rag_search':
        return 'Knowledge Base';
      case 'handoff_persona':
        return 'Handoff';
      case 'list_calendar_events':
      case 'create_calendar_event':
        return 'Calendar';
      case 'draft_sms':
      case 'read_sms':
      case 'send_sms':
        return 'Messages';
      case 'set_alarm':
      case 'set_timer':
        return 'Clock';
      case 'search_contacts':
        return 'Contacts';
      case 'draft_email':
        return 'Email';
      case 'search_maps':
        return 'Maps';
      case 'dial_number':
        return 'Phone';
      case 'web_search':
        return 'Web Search';
      case 'fetch_url':
        return 'Web Page';
      case 'wikipedia_search':
        return 'Wikipedia';
      case 'arxiv_search':
        return 'arXiv';
      case 'open_url':
        return 'Browser';
      case 'shell_exec':
        return 'Shell';
      case 'workspace_write':
        return 'Write File';
      case 'workspace_read':
        return 'Read File';
      case 'surface_artifact':
        return 'Artifact';
      default:
        return toolName;
    }
  }

  static String buildHumanSummary(
    String toolName,
    Map<String, dynamic> args, {
    required ToolCallStatus status,
    String? appName,
  }) {
    final running = status == ToolCallStatus.running;
    final waiting = status == ToolCallStatus.awaitingConfirmation;
    final failed = status == ToolCallStatus.failed ||
        status == ToolCallStatus.blocked ||
        status == ToolCallStatus.cancelled;

    String? str(String key) {
      final v = args[key];
      if (v is String && v.trim().isNotEmpty) return v.trim();
      return null;
    }

    final resolvedApp = appName ?? defaultFamilyLabel(toolName);
    switch (toolName) {
      case 'list_calendar_events':
        if (running) return 'Checking $resolvedApp...';
        if (failed) return 'Could not read $resolvedApp';
        return 'Checked $resolvedApp events';
      case 'create_calendar_event':
        final title = str('title') ?? 'meeting';
        final start = str('start');
        final when = start != null ? ' for $start' : '';
        if (running) return 'Creating $title$when...';
        if (waiting) return 'Create $title$when?';
        if (failed) return 'Failed to create $title';
        return 'Created $title$when';
      case 'set_alarm':
        final h = args['hour'];
        final m = args['minute'];
        final time = (h is num && m is num)
            ? '${h.toInt().toString().padLeft(2, '0')}:${m.toInt().toString().padLeft(2, '0')}'
            : 'alarm';
        if (running) return 'Opening alarm for $time...';
        if (waiting) return 'Set alarm for $time?';
        if (failed) return 'Could not set alarm';
        return 'Set alarm for $time';
      case 'set_timer':
        final secs = (args['seconds'] as num?)?.toInt();
        final label = secs != null
            ? (secs >= 60 ? '${(secs / 60).round()}m timer' : '${secs}s timer')
            : 'timer';
        if (running) return 'Starting $label...';
        if (waiting) return 'Start $label?';
        if (failed) return 'Could not set timer';
        return 'Started $label';
      case 'draft_sms':
      case 'send_sms':
        final num = str('number') ?? 'contact';
        if (toolName == 'send_sms') {
          if (running) return 'Sending SMS to $num...';
          if (waiting) return 'Send SMS to $num?';
          if (failed) return 'SMS to $num failed';
          return 'Sent SMS to $num';
        }
        if (running) return 'Preparing SMS to $num...';
        if (waiting) return 'Open SMS draft to $num?';
        if (failed) return 'Could not draft SMS';
        return 'Opened SMS draft to $num';
      case 'read_sms':
        if (running) return 'Reading recent messages...';
        if (waiting) return 'Read recent SMS messages?';
        if (failed) return 'Could not read SMS';
        return 'Read recent messages';
      case 'draft_email':
        final to = str('recipient') ?? 'recipient';
        if (running) return 'Drafting email to $to...';
        if (waiting) return 'Draft email to $to?';
        if (failed) return 'Could not draft email';
        return 'Prepared email to $to';
      case 'search_contacts':
        final q = str('query') ?? 'contacts';
        if (running) return 'Searching contacts for "$q"...';
        if (failed) return 'Contacts lookup failed';
        return 'Searched contacts for "$q"';
      case 'device_telemetry':
      case 'system_info':
        if (running) return 'Reading device status...';
        if (failed) return 'Could not read device status';
        return 'Read device status';
      case 'calculator':
        final expr = str('expression') ?? 'expression';
        if (running) return 'Calculating $expr...';
        if (failed) return 'Calculation failed';
        return 'Calculated $expr';
      case 'notes':
        final title = str('title') ?? 'note';
        if (running) return 'Saving note "$title"...';
        if (waiting) return 'Save note "$title"?';
        if (failed) return 'Could not save note';
        return 'Saved note "$title"';
      case 'reminders':
        final title = str('title') ?? 'reminder';
        if (running) return 'Scheduling "$title"...';
        if (waiting) return 'Schedule reminder "$title"?';
        if (failed) return 'Could not schedule reminder';
        return 'Scheduled reminder "$title"';
      case 'clipboard':
        if (running) return 'Copying to clipboard...';
        if (waiting) return 'Copy text to clipboard?';
        if (failed) return 'Could not copy to clipboard';
        return 'Copied to clipboard';
      case 'read_clipboard':
        if (running) return 'Reading clipboard...';
        if (waiting) return 'Read system clipboard?';
        if (failed) return 'Could not read clipboard';
        return 'Read clipboard';
      case 'local_rag_search':
        final q = str('query') ?? 'documents';
        if (running) return 'Searching documents for "$q"...';
        if (failed) return 'Document search failed';
        return 'Searched documents for "$q"';
      case 'handoff_persona':
        final target = str('persona_id') ?? 'assistant';
        if (running) return 'Delegating to $target...';
        if (failed) return 'Handoff to $target failed';
        return 'Delegated to $target';
      case 'web_search':
        final q = str('query') ?? 'query';
        if (running) return 'Searching the web for "$q"...';
        if (waiting) return 'Search the web for "$q"?';
        if (failed) return 'Web search failed';
        return 'Searched the web for "$q"';
      case 'wikipedia_search':
        final q = str('query') ?? 'query';
        if (running) return 'Searching Wikipedia for "$q"...';
        if (waiting) return 'Search Wikipedia for "$q"?';
        if (failed) return 'Wikipedia search failed';
        return 'Searched Wikipedia for "$q"';
      case 'arxiv_search':
        final q = str('query') ?? 'query';
        if (running) return 'Searching arXiv for "$q"...';
        if (waiting) return 'Search arXiv for "$q"?';
        if (failed) return 'arXiv search failed';
        return 'Searched arXiv for "$q"';
      case 'fetch_url':
        final url = str('url') ?? 'page';
        if (running) return 'Reading $url...';
        if (waiting) return 'Read $url?';
        if (failed) return 'Could not read the page';
        return 'Read $url';
      case 'open_url':
        final url = str('url') ?? 'link';
        if (running) return 'Opening $url...';
        if (waiting) return 'Open $url?';
        if (failed) return 'Blocked opening link';
        return 'Opened $url';
      case 'search_maps':
        final q = str('query') ?? 'place';
        if (running) return 'Searching maps for "$q"...';
        if (waiting) return 'Open maps for "$q"?';
        if (failed) return 'Could not open maps';
        return 'Searched maps for "$q"';
      case 'dial_number':
        final num = str('number') ?? 'number';
        if (running) return 'Opening dialer for $num...';
        if (waiting) return 'Open dialer for $num?';
        if (failed) return 'Could not open dialer';
        return 'Opened dialer for $num';
      case 'shell_exec':
        final title = str('title');
        final cmd = title ?? str('command') ?? 'command';
        final shortCmd = cmd.length > 48 ? '${cmd.substring(0, 48)}…' : cmd;
        final bg = args['background'] == true;
        // A model's title already says what happens ("Run tests"), so it takes
        // no verb of ours; a bare command does.
        String named(String verb) =>
            title == null ? '$verb $shortCmd' : '$verb: $shortCmd';
        if (waiting) return title == null ? 'Run $shortCmd?' : '$shortCmd?';
        if (bg && running) return 'Started background: $shortCmd';
        if (running) return title == null ? 'Running $shortCmd' : shortCmd;
        if (status == ToolCallStatus.cancelled) return named('Declined');
        if (status == ToolCallStatus.blocked) return named('Blocked');
        if (failed) return 'Command failed: $shortCmd';
        if (bg) return 'Watching background: $shortCmd';
        return title == null ? 'Ran $shortCmd' : shortCmd;
      case 'workspace_write':
        final p = str('path') ?? 'file';
        if (waiting) return 'Write $p?';
        if (running) return 'Writing $p...';
        if (failed) return 'Could not write $p';
        return 'Wrote $p';
      case 'workspace_read':
        final p = str('path') ?? 'file';
        if (running) return 'Reading $p...';
        if (failed) return 'Could not read $p';
        return 'Read $p';
      case 'surface_artifact':
        final p = str('path') ?? 'artifact';
        if (running) return 'Loading $p...';
        if (failed) return 'Could not load $p';
        return 'Attached $p';
      default:
        return running ? 'Running $toolName...' : 'Used $toolName';
    }
  }

  static String? connectorFor(String toolName) =>
      LocalAppConnectorService.connectorForTool(toolName);
}
