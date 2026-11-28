import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// In-app update from GitHub releases (Android only). On launch the app asks
/// GitHub for the latest release; when its version is newer than the
/// installed one it offers the release's APK, which AppUpdate.kt downloads
/// and hands to Android's installer. The user confirms the install there.
const _device = MethodChannel('classync/device');
const _latest =
    'https://api.github.com/repos/mahtamun-hoque-fahim/clasSync/releases/latest';

class UpdateInfo {
  final String version, notes, apkUrl;

  const UpdateInfo({
    required this.version,
    required this.notes,
    required this.apkUrl,
  });
}

/// True when [latest] ("1.4.0") is a higher x.y.z than [current].
bool isNewer(String latest, String current) {
  List<int> parts(String v) => [
        for (final p in v.split('+').first.split('.'))
          int.tryParse(p.trim()) ?? 0,
      ];
  final a = parts(latest), b = parts(current);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// Reads GitHub's release JSON; null when it carries no APK.
UpdateInfo? parseRelease(Map<String, dynamic> json) {
  final tag = json['tag_name'];
  final assets = json['assets'];
  if (tag is! String || assets is! List) return null;
  for (final a in assets) {
    if (a is Map && '${a['name']}'.endsWith('.apk')) {
      return UpdateInfo(
        version: tag.startsWith('v') ? tag.substring(1) : tag,
        notes: json['body'] is String ? json['body'] as String : '',
        apkUrl: '${a['browser_download_url']}',
      );
    }
  }
  return null;
}

/// The newer release, or null (up to date, offline, not Android, or any
/// failure - an update check must never get in the way of the app).
Future<UpdateInfo?> checkForUpdate() async {
  if (kIsWeb || !Platform.isAndroid) return null;
  try {
    final current = await _device.invokeMethod<String>('appVersion') ?? '0';
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    final req = await client.getUrl(Uri.parse(_latest));
    req.headers.set('Accept', 'application/vnd.github+json');
    final res = await req.close();
    if (res.statusCode != 200) return null;
    final body = await res.transform(utf8.decoder).join();
    client.close();
    final info = parseRelease(jsonDecode(body) as Map<String, dynamic>);
    return info != null && isNewer(info.version, current) ? info : null;
  } catch (e) {
    debugPrint('Update check failed: $e');
    return null;
  }
}

/// Offers [info] in a dialog; on Update downloads it and opens the installer.
Future<void> offerUpdate(BuildContext context, UpdateInfo info) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Update to v${info.version}'),
      content: SingleChildScrollView(
        child: Text(info.notes.isEmpty ? 'A new version is ready.' : info.notes),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Later'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Update'),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
    const SnackBar(content: Text('Downloading the update...')),
  );
  try {
    final status = await _device.invokeMethod<String>('installUpdate', info.apkUrl);
    messenger.hideCurrentSnackBar();
    if (status == 'needs_permission') {
      // Android opened its "install unknown apps" screen; offer the update
      // again when the user comes back from it.
      late final AppLifecycleListener back;
      back = AppLifecycleListener(onResume: () {
        back.dispose();
        if (context.mounted) offerUpdate(context, info);
      });
    }
  } on PlatformException catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('Update failed: ${e.message ?? e.code}')),
    );
  }
}
