import 'dart:async';
import 'dart:io';

import 'package:alisthelper/model/release_info.dart';
import 'package:alisthelper/model/updater_state.dart';
import 'package:alisthelper/provider/rclone_provider.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/utils/native/file_helper.dart';
import 'package:alisthelper/utils/textutils.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

final updaterProvider =
    NotifierProvider<UpdaterNotifier, UpdaterState>(UpdaterNotifier.new);

final rcloneLatestReleaseProvider =
    AsyncNotifierProvider<RcloneLatestReleaseNotifier, ReleaseInfo?>(
        RcloneLatestReleaseNotifier.new);

class UpdaterNotifier extends Notifier<UpdaterState> {
  final Dio _dio = Dio();
  final Logger _logger = Logger();
  final Set<StreamSubscription<List<int>>> _subscriptions = {};

  @override
  UpdaterState build() {
    ref.onDispose(() {
      for (final sub in _subscriptions) {
        unawaited(sub.cancel());
      }
      _subscriptions.clear();
      _dio.close();
    });
    return const UpdaterState();
  }

  void _trackSubscription(StreamSubscription<List<int>> sub) {
    _subscriptions.add(sub);
    sub.onDone(() => _subscriptions.remove(sub));
  }

  String get _rcloneDirectory => ref.read(settingsProvider).rcloneDirectory;

  Future<void> getRcloneCurrentVersion() async {
    final rcloneDirectory = _rcloneDirectory;
    try {
      final Process process;
      if (Platform.isWindows) {
        process = await Process.start(
          '$rcloneDirectory\\rclone.exe',
          ['version'],
          workingDirectory: rcloneDirectory,
        );
      } else {
        process = await Process.start(
          '$rcloneDirectory/rclone',
          ['version'],
          workingDirectory: rcloneDirectory,
        );
      }
      _trackSubscription(process.stdout.listen((data) {
        if (!ref.mounted) return;
        final text = TextUtils.stdDecode(data, false);
        _parseVersion(text);
      }));
      _trackSubscription(process.stderr.listen((data) {
        final text = TextUtils.stdDecode(data, false);
        _logger.e('stderr: $text');
      }));
    } on ProcessException catch (e) {
      _logger.e('ProcessException: $e');
    }
  }

  void _parseVersion(String output) {
    final versionRegExp = RegExp(r'rclone v([\d.]+)');
    final match = versionRegExp.firstMatch(output);
    if (match != null) {
      final version = 'v${match.group(1)}';
      _logger.d('Current version: $version');
      state = state.copyWith(rcloneCurrentVersion: version);
    }
  }

  Future<void> installRclone(String downloadLink) async {
    final rcloneDirectory = _rcloneDirectory;
    state = state.copyWith(upgradeStatus: UpgradeStatus.installing);
    try {
      final targetArchiveFile = '$rcloneDirectory/rclonenew.zip';
      await _dio.download(downloadLink, targetArchiveFile);
      FileHelper.extractRclone(targetArchiveFile, rcloneDirectory);
      await File(targetArchiveFile).delete();
      if (!ref.mounted) return;
      await getRcloneCurrentVersion();
      if (!ref.mounted) return;
      state = state.copyWith(upgradeStatus: UpgradeStatus.complete);
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(upgradeStatus: UpgradeStatus.idle);
      }
      rethrow;
    }
  }

  Future<void> upgradeRclone(String downloadLink) async {
    final rcloneDirectory = _rcloneDirectory;
    state = state.copyWith(upgradeStatus: UpgradeStatus.installing);
    try {
      final targetArchiveFile = '$rcloneDirectory/rclonenew.zip';
      final backupFolder = '$rcloneDirectory/.old';
      final currentRclone = Platform.isWindows
          ? '$rcloneDirectory/rclone.exe'
          : '$rcloneDirectory/rclone';
      final backupFile = Platform.isWindows
          ? '$backupFolder/rclone-${state.rcloneCurrentVersion}.exe'
          : '$backupFolder/rclone-${state.rcloneCurrentVersion}';

      await _dio.download(downloadLink, targetArchiveFile);
      await ref.read(rcloneProvider.notifier).endRclone();
      if (!await Directory(backupFolder).exists()) {
        await Directory(backupFolder).create();
      }
      if (await File(backupFile).exists()) {
        await File(backupFile).delete();
      }
      await File(currentRclone).rename(backupFile);
      FileHelper.extractRclone(targetArchiveFile, rcloneDirectory);
      await File(targetArchiveFile).delete();
      if (!ref.mounted) return;
      await getRcloneCurrentVersion();
      if (!ref.mounted) return;
      state = state.copyWith(upgradeStatus: UpgradeStatus.complete);
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(upgradeStatus: UpgradeStatus.idle);
      }
      rethrow;
    }
  }
}

class RcloneLatestReleaseNotifier extends AsyncNotifier<ReleaseInfo?> {
  @override
  FutureOr<ReleaseInfo?> build() => null;

  Future<void> fetch() async {
    state = const AsyncLoading();
    final platformKey = Platform.isWindows
        ? 'windows'
        : (Platform.isMacOS ? 'darwin' : 'linux');
    final result = await AsyncValue.guard(() async {
      final release = await ReleaseInfo.fetchLatestFromGitHub(
        repo: 'rclone/rclone',
        platformKey: platformKey,
      );
      if (ref.mounted &&
          ref.read(updaterProvider).rcloneCurrentVersion == 'v1.0.0') {
        unawaited(
            ref.read(updaterProvider.notifier).getRcloneCurrentVersion());
      }
      return release;
    });
    if (!ref.mounted) return;
    state = result;
  }
}
