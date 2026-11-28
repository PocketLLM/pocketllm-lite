import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/local_app_connector_service.dart';

void main() {
  test('resolves real apps, caches icons by packageName, and reports status',
      () async {
    final pngBytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
    var resolveCalls = 0;

    final service = LocalAppConnectorService(
      invoker: (method, [args]) async {
        if (method == 'resolveApps') {
          resolveCalls++;
          return {
            'calendar': {
              'installed': true,
              'packageName': 'com.google.android.calendar',
              'appName': 'Google Calendar',
              'iconPng': pngBytes,
              'readGranted': true,
              'writeGranted': true,
              'restrictedLikely': false,
              'isSideloaded': true,
              'sdkInt': 36,
            },
            'sms': {
              'installed': true,
              'packageName': 'com.google.android.apps.messaging',
              'appName': 'Messages',
              'iconPng': pngBytes,
              'readGranted': false,
              'writeGranted': false,
              'restrictedLikely': true,
              'isSideloaded': true,
              'sdkInt': 36,
            },
            'contacts': {
              'installed': false,
              'packageName': null,
              'appName': null,
              'iconPng': null,
            },
          };
        }
        if (method == 'getPermissionStatuses') {
          return {
            'POST_NOTIFICATIONS': true,
            'isSideloaded': true,
            'sdkInt': 36,
          };
        }
        if (method == 'resolvePackageIcon') {
          return {'installed': false};
        }
        return null;
      },
    );

    final apps = await service.resolveAllApps();
    expect(resolveCalls, 1);
    expect(apps['calendar']!.status, AppPermissionStatus.granted);
    expect(apps['calendar']!.appName, 'Google Calendar');
    expect(apps['sms']!.status, AppPermissionStatus.restricted);
    expect(apps['contacts']!.status, AppPermissionStatus.unavailable);
    expect(apps['contacts']!.displayName, 'No app found');
    expect(apps['notifications']!.status, AppPermissionStatus.granted);

    // Cached icon lookup works without re-querying native side.
    expect(
      service.getCachedIconForPackage('com.google.android.calendar'),
      equals(pngBytes),
    );
    expect(
      await service.loadIconForPackage('com.google.android.calendar'),
      equals(pngBytes),
    );
    expect(resolveCalls, 1);

    // Uninstalled package falls back to null cleanly.
    expect(await service.loadIconForPackage('com.deleted.app'), isNull);
    expect(service.grantedAppCount, 2); // calendar + notifications
  });
}
