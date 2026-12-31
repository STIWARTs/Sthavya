import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseTitle,
    required this.releaseNotes,
    required this.downloadUrl,
    required this.releasePageUrl,
  });

  final String currentVersion;
  final String latestVersion;
  final String releaseTitle;
  final String releaseNotes;
  final String downloadUrl;
  final String releasePageUrl;
}

sealed class AppUpdateResult {
  const AppUpdateResult();
}

final class AppUpdateAvailable extends AppUpdateResult {
  const AppUpdateAvailable(this.info);
  final AppUpdateInfo info;
}

final class AppUpToDate extends AppUpdateResult {
  const AppUpToDate(this.currentVersion);
  final String currentVersion;
}

final class AppUpdateCheckFailed extends AppUpdateResult {
  const AppUpdateCheckFailed(this.message);
  final String message;
}

String normalizeVersion(String raw) {
  var v = raw.trim();
  if (v.startsWith('v') || v.startsWith('V')) {
    v = v.substring(1);
  }
  final plus = v.indexOf('+');
  if (plus != -1) v = v.substring(0, plus);
  final dash = v.indexOf('-');
  if (dash != -1) v = v.substring(0, dash);
  return v.trim();
}

bool isNewerVersion(String currentRaw, String latestRaw) {
  final currentParts = normalizeVersion(currentRaw)
      .split('.')
      .map((p) => int.tryParse(p) ?? 0)
      .toList();
  final latestParts = normalizeVersion(latestRaw)
      .split('.')
      .map((p) => int.tryParse(p) ?? 0)
      .toList();
  final maxLen = currentParts.length > latestParts.length
      ? currentParts.length
      : latestParts.length;
  for (var i = 0; i < maxLen; i++) {
    final c = i < currentParts.length ? currentParts[i] : 0;
    final l = i < latestParts.length ? latestParts[i] : 0;
    if (l > c) return true;
    if (l < c) return false;
  }
  return false;
}

AppUpdateResult parseGithubReleaseResponse({
  required String body,
  required String currentVersion,
}) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic>) {
    return const AppUpdateCheckFailed('Invalid update response.');
  }
  final tagName = (decoded['tag_name'] as String?)?.trim() ?? '';
  final latestVersion = normalizeVersion(tagName);
  if (latestVersion.isEmpty) {
    return const AppUpdateCheckFailed('Latest release tag is missing.');
  }
  if (!isNewerVersion(currentVersion, latestVersion)) {
    return AppUpToDate(normalizeVersion(currentVersion));
  }

  final htmlUrl =
      (decoded['html_url'] as String?)?.trim() ??
      AppUpdateService.releasesPageUrl;
  var downloadUrl = htmlUrl;
  final assets = decoded['assets'];
  if (assets is List) {
    for (final asset in assets) {
      if (asset is Map<String, dynamic>) {
        final name = (asset['name'] as String?)?.toLowerCase() ?? '';
        final url = (asset['browser_download_url'] as String?)?.trim() ?? '';
        if (name.endsWith('.apk') && url.isNotEmpty) {
          downloadUrl = url;
          break;
        }
      }
    }
  }

  final releaseTitle =
      (decoded['name'] as String?)?.trim().isNotEmpty == true
      ? (decoded['name'] as String).trim()
      : 'STHAVYA v$latestVersion';
  final rawNotes = (decoded['body'] as String?)?.trim() ?? '';

  return AppUpdateAvailable(
    AppUpdateInfo(
      currentVersion: normalizeVersion(currentVersion),
      latestVersion: latestVersion,
      releaseTitle: releaseTitle,
      releaseNotes: rawNotes,
      downloadUrl: downloadUrl,
      releasePageUrl: htmlUrl,
    ),
  );
}

class AppUpdateService {
  const AppUpdateService._();

  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/STIWARTs/Sthavya/releases/latest';
  static const String releasesPageUrl =
      'https://github.com/STIWARTs/Sthavya/releases/latest';
  static const String dismissedVersionPrefsKey =
      'sthavya.dismissed_update_version';

  static Future<String> getCurrentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final v = normalizeVersion(info.version);
      return v.isEmpty ? '1.4.3' : v;
    } catch (_) {
      return '1.4.3';
    }
  }

  static Future<AppUpdateResult> checkForUpdate({
    http.Client? httpClient,
    String? currentVersionOverride,
  }) async {
    final ownsClient = httpClient == null;
    final client = httpClient ?? http.Client();
    try {
      final current = currentVersionOverride ?? await getCurrentVersion();
      final response = await client
          .get(
            Uri.parse(latestReleaseApiUrl),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'sthavya-mobile',
            },
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        return AppUpdateCheckFailed(
          'Could not check for updates (${response.statusCode}).',
        );
      }
      return parseGithubReleaseResponse(
        body: response.body,
        currentVersion: current,
      );
    } catch (_) {
      return const AppUpdateCheckFailed(
        "Couldn't check for updates. Check your connection.",
      );
    } finally {
      if (ownsClient) client.close();
    }
  }

  static Future<bool> openDownload(AppUpdateInfo info) async {
    final candidates = [
      info.downloadUrl,
      if (info.releasePageUrl != info.downloadUrl) info.releasePageUrl,
    ];
    for (final raw in candidates) {
      final uri = Uri.tryParse(raw);
      if (uri == null) continue;
      try {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) return true;
      } catch (_) {}
    }
    return false;
  }
}

String _cleanNotesForDialog(String raw) {
  final lines = raw
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .where((line) => !line.startsWith('## '))
      .where((line) => !line.toLowerCase().startsWith('download `'))
      .map((line) {
        var s = line.replaceAll(RegExp(r'^#{1,6}\s+'), '');
        s = s.replaceAll(RegExp(r'^[-*]\s+'), '• ');
        s = s.replaceAll('**', '');
        s = s.replaceAll('`', '');
        s = s.replaceAll(RegExp(r'\[([^\]]+)\]\([^)]+\)'), r'$1');
        return s;
      })
      .take(6)
      .toList();
  return lines.join('\n');
}

/// Shows the update popup. Returns `true` if the user tapped "Update now",
/// `false` if they tapped "Later".
Future<bool> showAppUpdateDialog(
  BuildContext context,
  AppUpdateInfo info,
) async {
  final t = SthavyaTokens.of(context);
  final notes = _cleanNotesForDialog(info.releaseNotes);
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => AlertDialog(
      backgroundColor: t.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
      contentPadding: const EdgeInsets.fromLTRB(22, 12, 22, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: SthavyaColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.download,
              size: 20,
              color: SthavyaColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Update available',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  'v${info.currentVersion} → v${info.latestVersion}',
                  style: SthavyaTheme.tabular(
                    Theme.of(ctx).textTheme.bodySmall ?? const TextStyle(),
                  ).copyWith(
                    color: SthavyaColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 240),
        child: SingleChildScrollView(
          child: Text(
            notes.isNotEmpty
                ? notes
                : 'A newer version (${info.releaseTitle}) is available on GitHub Releases.',
            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
              color: t.inkSoft,
              height: 1.45,
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Later'),
        ),
        FilledButton.icon(
          key: const Key('app-update-now-button'),
          onPressed: () => Navigator.of(ctx).pop(true),
          icon: const Icon(LucideIcons.download, size: 16),
          label: const Text('Update now'),
        ),
      ],
    ),
  );

  if (result == true) {
    final ok = await AppUpdateService.openDownload(info);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the download link.'),
        ),
      );
    }
    return true;
  }
  return false;
}
