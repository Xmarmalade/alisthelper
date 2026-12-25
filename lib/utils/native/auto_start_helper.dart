import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Currently, only works for desktop platforms supporting LaunchAtLogin
Future<void> initAutoStartAndOpenSettings(bool value) async {
  try {
    if (!LaunchAtLogin.isSupported()) {
      return;
    }

    final LaunchAtLogin? launchAtLogin;
    if (Platform.isMacOS) {
      // SMAppService registers the main application bundle directly.
      launchAtLogin = LaunchAtLogin.create();
    } else {
      // In case somebody doesn't use msix
      final packageInfo = await PackageInfo.fromPlatform();
      launchAtLogin = LaunchAtLogin.createWithIdAndDisplayName(
        packageInfo.appName,
        packageInfo.appName,
      );
    }
    if (launchAtLogin == null) {
      return;
    }

    try {
      if (!Platform.isMacOS) {
        final configured = launchAtLogin.setProgram(
          Platform.resolvedExecutable,
          ['autostart'],
        );
        if (!configured) {
          debugPrint('Failed to configure launch-at-login program.');
        }
      }

      // We just add this entry so we have the same behaviour like in msix
      final updated = value ? launchAtLogin.enable() : launchAtLogin.disable();
      if (!updated) {
        debugPrint('Failed to ${value ? 'enable' : 'disable'} launch-at-login.');
      }
    } finally {
      launchAtLogin.dispose();
    }
  } catch (e) {
    debugPrint('Updating auto-start failed: $e');
  }
}
