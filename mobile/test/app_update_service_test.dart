import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sthavya_mobile/app/services/app_update_service.dart';

void main() {
  test('isNewerVersion compares semantic versions accurately', () {
    expect(isNewerVersion('1.4.3', '1.4.4'), isTrue);
    expect(isNewerVersion('v1.4.3+7', 'v1.4.10'), isTrue);
    expect(isNewerVersion('1.4.3', '2.0.0'), isTrue);
    expect(isNewerVersion('1.4.3', '1.4.3'), isFalse);
    expect(isNewerVersion('1.5.0', '1.4.9'), isFalse);
  });

  test('parseGithubReleaseResponse detects newer APK release', () {
    final payload = jsonEncode({
      'tag_name': 'v1.4.4',
      'name': 'STHAVYA v1.4.4',
      'html_url': 'https://github.com/STIWARTs/Sthavya/releases/tag/v1.4.4',
      'body': '## Notes\n- Fixed map blackout on keyboard',
      'assets': [
        {
          'name': 'sthavya-v1.4.4.apk',
          'browser_download_url':
              'https://github.com/STIWARTs/Sthavya/releases/download/v1.4.4/sthavya-v1.4.4.apk',
        },
      ],
    });

    final result = parseGithubReleaseResponse(
      body: payload,
      currentVersion: '1.4.3',
    );
    expect(result, isA<AppUpdateAvailable>());
    final info = (result as AppUpdateAvailable).info;
    expect(info.latestVersion, '1.4.4');
    expect(info.downloadUrl, endsWith('sthavya-v1.4.4.apk'));
  });

  test('parseGithubReleaseResponse returns up-to-date when equal', () {
    final payload = jsonEncode({
      'tag_name': 'v1.4.3',
      'html_url': 'https://github.com/STIWARTs/Sthavya/releases/tag/v1.4.3',
    });

    final result = parseGithubReleaseResponse(
      body: payload,
      currentVersion: '1.4.3',
    );
    expect(result, isA<AppUpToDate>());
  });
}
