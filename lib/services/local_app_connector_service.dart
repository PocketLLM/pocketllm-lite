import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppConnectorId {
  AppConnectorId._();

  static const calendar = 'calendar';
  static const sms = 'sms';
  static const clock = 'clock';
  static const contacts = 'contacts';
  static const email = 'email';
  static const maps = 'maps';
  static const phone = 'phone';
  static const notifications = 'notifications';

  static const all = [
    calendar,
    sms,
    clock,
    contacts,
    email,
    maps,
    phone,
    notifications,
  ];
}

enum AppPermissionStatus {
  granted,
  draftOnly,
  needsPermission,
  restricted,
  unavailable,
}

class ResolvedAppInfo {
  final String connectorId;
  final bool installed;
  final String? packageName;
  final String? appName;
  final Uint8List? iconPng;
  final bool readGranted;
  final bool writeGranted;
  final bool isRestrictedLikely;
  final bool isSideloaded;
  final int sdkInt;

  const ResolvedAppInfo({
    required this.connectorId,
    required this.installed,
    this.packageName,
    this.appName,
    this.iconPng,
    this.readGranted = false,
    this.writeGranted = false,
    this.isRestrictedLikely = false,
    this.isSideloaded = false,
    this.sdkInt = 0,
  });

  AppPermissionStatus get status {
    if (!installed && connectorId != AppConnectorId.notifications) {
      return AppPermissionStatus.unavailable;
    }
    switch (connectorId) {
      case AppConnectorId.calendar:
        if (readGranted && writeGranted) return AppPermissionStatus.granted;
        if (readGranted) return AppPermissionStatus.draftOnly;
        return AppPermissionStatus.needsPermission;
      case AppConnectorId.contacts:
        return readGranted
            ? AppPermissionStatus.granted
            : AppPermissionStatus.needsPermission;
      case AppConnectorId.sms:
        if (readGranted || writeGranted) return AppPermissionStatus.granted;
        if (isRestrictedLikely) return AppPermissionStatus.restricted;
        return AppPermissionStatus.draftOnly;
      case AppConnectorId.clock:
        return AppPermissionStatus.granted;
      case AppConnectorId.email:
      case AppConnectorId.maps:
      case AppConnectorId.phone:
        return AppPermissionStatus.draftOnly;
      case AppConnectorId.notifications:
        return readGranted
            ? AppPermissionStatus.granted
            : AppPermissionStatus.needsPermission;
      default:
        return AppPermissionStatus.unavailable;
    }
  }

  String get statusLabel {
    switch (status) {
      case AppPermissionStatus.granted:
        return 'Granted';
      case AppPermissionStatus.draftOnly:
        return 'Draft Only (Safe)';
      case AppPermissionStatus.needsPermission:
        return 'Needs Permission';
      case AppPermissionStatus.restricted:
        return 'Restricted (Unlock)';
      case AppPermissionStatus.unavailable:
        return 'Unavailable';
    }
  }

  String get displayName {
    if (appName != null && appName!.trim().isNotEmpty) return appName!.trim();
    if (!installed && connectorId != AppConnectorId.notifications) {
      return 'No app found';
    }
    return defaultLabelFor(connectorId);
  }

  static String defaultLabelFor(String connectorId) {
    switch (connectorId) {
      case AppConnectorId.calendar:
        return 'Calendar';
      case AppConnectorId.sms:
        return 'Messages';
      case AppConnectorId.clock:
        return 'Clock';
      case AppConnectorId.contacts:
        return 'Contacts';
      case AppConnectorId.email:
        return 'Email';
      case AppConnectorId.maps:
        return 'Maps';
      case AppConnectorId.phone:
        return 'Phone';
      case AppConnectorId.notifications:
        return 'Notifications';
      default:
        return connectorId;
    }
  }

  factory ResolvedAppInfo.fromMap(
    String connectorId,
    Map<dynamic, dynamic> map,
  ) {
    final rawIcon = map['iconPng'];
    Uint8List? bytes;
    if (rawIcon is Uint8List && rawIcon.isNotEmpty) {
      bytes = rawIcon;
    } else if (rawIcon is List<int> && rawIcon.isNotEmpty) {
      bytes = Uint8List.fromList(rawIcon);
    }
    return ResolvedAppInfo(
      connectorId: connectorId,
      installed: map['installed'] == true ||
          connectorId == AppConnectorId.notifications,
      packageName: map['packageName'] as String?,
      appName: map['appName'] as String?,
      iconPng: bytes,
      readGranted: map['readGranted'] == true,
      writeGranted: map['writeGranted'] == true,
      isRestrictedLikely: map['restrictedLikely'] == true,
      isSideloaded: map['isSideloaded'] == true,
      sdkInt: (map['sdkInt'] as num?)?.toInt() ?? 0,
    );
  }

  ResolvedAppInfo copyWith({
    bool? readGranted,
    bool? writeGranted,
    bool? isRestrictedLikely,
    bool? isSideloaded,
    int? sdkInt,
  }) {
    return ResolvedAppInfo(
      connectorId: connectorId,
      installed: installed,
      packageName: packageName,
      appName: appName,
      iconPng: iconPng,
      readGranted: readGranted ?? this.readGranted,
      writeGranted: writeGranted ?? this.writeGranted,
      isRestrictedLikely: isRestrictedLikely ?? this.isRestrictedLikely,
      isSideloaded: isSideloaded ?? this.isSideloaded,
      sdkInt: sdkInt ?? this.sdkInt,
    );
  }
}

typedef ConnectorInvoker = Future<dynamic> Function(
  String method, [
  Map<String, dynamic>? arguments,
]);

/// Bridge to native Android local app connectors (`pocketllm_lite/connectors`)
/// with in-memory icon caching by packageName and graceful fallbacks.
class LocalAppConnectorService extends ChangeNotifier {
  static const _channel = MethodChannel('pocketllm_lite/connectors');

  final ConnectorInvoker _invoke;
  final Map<String, Uint8List> _iconCacheByPackage = {};
  final Map<String, ResolvedAppInfo> _appCache = {};
  Map<String, dynamic> _permissionStatuses = const {};
  bool _loaded = false;

  LocalAppConnectorService({ConnectorInvoker? invoker})
      : _invoke = invoker ?? _defaultInvoke;

  static Future<dynamic> _defaultInvoke(
    String method, [
    Map<String, dynamic>? arguments,
  ]) async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<dynamic>(method, arguments);
    } on MissingPluginException {
      return null;
    }
  }

  bool get isLoaded => _loaded;
  Map<String, ResolvedAppInfo> get apps => Map.unmodifiable(_appCache);
  Map<String, dynamic> get permissionStatuses =>
      Map.unmodifiable(_permissionStatuses);

  ResolvedAppInfo? getCachedApp(String connectorId) => _appCache[connectorId];

  Uint8List? getCachedIconForPackage(String? packageName) {
    if (packageName == null || packageName.isEmpty) return null;
    return _iconCacheByPackage[packageName];
  }

  int get grantedAppCount => _appCache.values
      .where(
        (app) =>
            app.status == AppPermissionStatus.granted ||
            app.status == AppPermissionStatus.draftOnly,
      )
      .length;

  Future<Map<String, ResolvedAppInfo>> resolveAllApps({
    bool forceRefresh = false,
  }) async {
    if (_loaded && !forceRefresh && _appCache.isNotEmpty) {
      return _appCache;
    }
    final raw = await _invoke('resolveApps', {
      'connectorIds': [
        AppConnectorId.calendar,
        AppConnectorId.sms,
        AppConnectorId.clock,
        AppConnectorId.contacts,
        AppConnectorId.email,
        AppConnectorId.maps,
        AppConnectorId.phone,
      ],
    });
    final statusesRaw = await _invoke('getPermissionStatuses');
    if (statusesRaw is Map) {
      _permissionStatuses = Map<String, dynamic>.from(statusesRaw);
    }

    if (raw is Map) {
      for (final entry in raw.entries) {
        final id = entry.key.toString();
        final value = entry.value;
        if (value is Map) {
          final info = ResolvedAppInfo.fromMap(id, value);
          _appCache[id] = info;
          if (info.packageName != null && info.iconPng != null) {
            _iconCacheByPackage[info.packageName!] = info.iconPng!;
          }
        }
      }
    }

    // Notifications connector uses app notification permission state.
    final notifGranted = _permissionStatuses['POST_NOTIFICATIONS'] == true;
    _appCache[AppConnectorId.notifications] = ResolvedAppInfo(
      connectorId: AppConnectorId.notifications,
      installed: true,
      appName: 'PocketLLM Reminders',
      readGranted: notifGranted,
      writeGranted: notifGranted,
      isSideloaded: _permissionStatuses['isSideloaded'] == true,
      sdkInt: (_permissionStatuses['sdkInt'] as num?)?.toInt() ?? 0,
    );

    _loaded = true;
    notifyListeners();
    return _appCache;
  }

  Future<void> refreshPermissions() async {
    await resolveAllApps(forceRefresh: true);
  }

  Future<Uint8List?> loadIconForPackage(String packageName) async {
    if (packageName.trim().isEmpty) return null;
    final cached = _iconCacheByPackage[packageName];
    if (cached != null) return cached;
    try {
      final raw = await _invoke('resolvePackageIcon', {
        'packageName': packageName,
      });
      if (raw is Map && raw['installed'] == true) {
        final info = ResolvedAppInfo.fromMap(
          (raw['connectorId'] as String?) ?? '',
          raw,
        );
        if (info.iconPng != null) {
          _iconCacheByPackage[packageName] = info.iconPng!;
          return info.iconPng;
        }
      }
    } on PlatformException {
      return null;
    }
    return null;
  }

  Future<Map<String, dynamic>> requestPermissions(
    List<String> permissions,
  ) async {
    final raw = await _invoke('requestPermissions', {
      'permissions': permissions,
    });
    if (raw is Map) {
      _permissionStatuses = Map<String, dynamic>.from(raw);
    }
    await resolveAllApps(forceRefresh: true);
    return _permissionStatuses;
  }

  Future<bool> openAppSettings() async {
    final res = await _invoke('openAppSettings');
    return res == true;
  }

  Future<List<Map<String, dynamic>>> listCalendarEvents({
    required int startMs,
    required int endMs,
    int limit = 15,
  }) async {
    final raw = await _invoke('calendarListEvents', {
      'startMs': startMs,
      'endMs': endMs,
      'limit': limit,
    });
    if (raw is List) {
      return [
        for (final item in raw)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    }
    return const [];
  }

  Future<Map<String, dynamic>> createCalendarEvent({
    required String title,
    required int startMs,
    required int endMs,
    String location = '',
    String description = '',
  }) async {
    final raw = await _invoke('calendarCreateEvent', {
      'title': title,
      'startMs': startMs,
      'endMs': endMs,
      'location': location,
      'description': description,
    });
    if (raw is Map) return Map<String, dynamic>.from(raw);
    throw StateError('Calendar event creation failed.');
  }

  Future<bool> draftCalendarEvent({
    required String title,
    int? startMs,
    int? endMs,
    String location = '',
  }) async {
    final raw = await _invoke('calendarDraftEvent', {
      'title': title,
      if (startMs != null) 'startMs': startMs,
      if (endMs != null) 'endMs': endMs,
      'location': location,
    });
    return raw == true;
  }

  Future<List<Map<String, dynamic>>> searchContacts(String query) async {
    final raw = await _invoke('contactsSearch', {'query': query});
    if (raw is List) {
      return [
        for (final item in raw)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    }
    return const [];
  }

  Future<bool> draftSms({required String number, required String body}) async {
    final raw = await _invoke('smsDraft', {'number': number, 'body': body});
    return raw == true;
  }

  Future<List<Map<String, dynamic>>> readRecentSms({int limit = 5}) async {
    final raw = await _invoke('smsReadRecent', {'limit': limit});
    if (raw is List) {
      return [
        for (final item in raw)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    }
    return const [];
  }

  Future<Map<String, dynamic>> sendDirectSms({
    required String number,
    required String body,
  }) async {
    final raw =
        await _invoke('smsSendDirect', {'number': number, 'body': body});
    if (raw is Map) return Map<String, dynamic>.from(raw);
    throw StateError('Direct SMS send failed.');
  }

  Future<bool> setAlarm({
    required int hour,
    required int minute,
    String label = '',
    List<int>? days,
  }) async {
    final raw = await _invoke('clockSetAlarm', {
      'hour': hour,
      'minute': minute,
      'label': label,
      if (days != null && days.isNotEmpty) 'days': days,
    });
    return raw == true;
  }

  Future<bool> setTimer({required int seconds, String label = ''}) async {
    final raw = await _invoke('clockSetTimer', {
      'seconds': seconds,
      'label': label,
    });
    return raw == true;
  }

  Future<Map<String, dynamic>> readClipboard() async {
    final raw = await _invoke('clipboardRead');
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {'available': false, 'text': ''};
  }

  static String? connectorForTool(String toolName) {
    switch (toolName) {
      case 'list_calendar_events':
      case 'create_calendar_event':
        return AppConnectorId.calendar;
      case 'draft_sms':
      case 'read_sms':
      case 'send_sms':
        return AppConnectorId.sms;
      case 'set_alarm':
      case 'set_timer':
        return AppConnectorId.clock;
      case 'search_contacts':
        return AppConnectorId.contacts;
      case 'draft_email':
        return AppConnectorId.email;
      case 'search_maps':
        return AppConnectorId.maps;
      case 'dial_number':
        return AppConnectorId.phone;
      case 'reminders':
        return AppConnectorId.notifications;
      default:
        return null;
    }
  }
}
