import 'dart:async';
import 'dart:io';

import 'package:alisthelper/model/alist_state.dart';
import 'package:alisthelper/model/release_info.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/utils/native/file_helper.dart';
import 'package:alisthelper/utils/native/tray_helper.dart';
import 'package:alisthelper/utils/textutils.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

final alistProvider =
    NotifierProvider<AlistNotifier, AlistState>(AlistNotifier.new);

final alistLatestReleaseProvider =
    AsyncNotifierProvider<AlistLatestReleaseNotifier, ReleaseInfo?>(
        AlistLatestReleaseNotifier.new);

class AlistNotifier extends Notifier<AlistState> {
  final Logger _logger = Logger();
  final Dio _dio = Dio();
  final Set<StreamSubscription<List<int>>> _subscriptions = {};

  @override
  AlistState build() {
    ref.onDispose(() {
      for (final sub in _subscriptions) {
        unawaited(sub.cancel());
      }
      _subscriptions.clear();
      _dio.close();
    });
    return const AlistState();
  }

  void _trackSubscription(StreamSubscription<List<int>> sub) {
    _subscriptions.add(sub);
    sub.onDone(() => _subscriptions.remove(sub));
  }

  String get _workDir => ref.read(settingsProvider).workingDirectory;
  List<String> get _alistArgs => ref.read(settingsProvider).alistArgs;
  String get _proxy => ref.read(settingsProvider).proxy ?? '';

  Future<void> setWorkDir(String workDir) async {
    await endAlist();
    await ref.read(settingsProvider.notifier).setWorkingDirectory(workDir);
  }

  Future<void> setAlistArgs(List<String> args) async {
    await endAlist();
    await ref.read(settingsProvider.notifier).setAlistArgs(args);
  }

  Future<void> setProxy(String proxy) async {
    await ref.read(settingsProvider.notifier).setProxy(proxy);
  }

  void addOutput(String text) {
    if (!ref.mounted) return;
    final lines = text.split('\n').where((line) => line.isNotEmpty).toList();
    if (lines.isEmpty) return;

    var isRunning = state.isRunning;
    var url = state.url;
    for (final line in lines) {
      if (line.contains('start HTTP server @')) {
        final parsedUrl = _parseServerUrl(line);
        if (parsedUrl != null) {
          isRunning = true;
          url = parsedUrl;
        }
      }
    }
    state = state.copyWith(
      output: [...state.output, ...lines],
      isRunning: isRunning,
      url: url,
    );
  }

  String? _parseServerUrl(String text) {
    var normalized = text;
    if (normalized.contains('FATA')) {
      normalized = normalized.split('FATA')[0].trim();
    }
    final atParts = normalized.split('@');
    if (atParts.length < 2) return null;
    final hostParts = atParts[1].trim().split(':');
    if (hostParts.length < 2) return null;
    final port = hostParts[1].trim();
    return 'http://localhost:$port';
  }

  Future<void> startAlist() async {
    final workDir = _workDir;
    final alistArgs = _alistArgs;
    final proxy = _proxy;

    final Map<String, String> envVars = Map.from(Platform.environment);
    if (proxy.isNotEmpty) {
      envVars['http_proxy'] = proxy;
      envVars['https_proxy'] = proxy;
      addOutput('Proxy: $proxy');
    }
    await changeTray(true);
    if (!ref.mounted) return;

    final Process process;
    if (Platform.isWindows) {
      process = await Process.start(
        '$workDir\\alist.exe',
        alistArgs,
        workingDirectory: workDir,
        environment: envVars,
      );
    } else {
      process = await Process.start(
        '$workDir/alist',
        alistArgs,
        workingDirectory: workDir,
        environment: envVars,
      );
    }

    _trackSubscription(process.stdout.listen((data) {
      final text = TextUtils.stdDecode(data, false);
      addOutput(text);
    }));
    _trackSubscription(process.stderr.listen((data) {
      final text = TextUtils.stdDecode(data, false);
      addOutput(text);
    }));
  }

  Future<void> endAlist() async {
    if (!ref.mounted) return;
    state = state.copyWith(isRunning: false);
    final Process process;
    if (Platform.isWindows) {
      process = await Process.start('taskkill', ['/f', '/im', 'alist.exe']);
    } else {
      process = await Process.start('pkill', ['alist']);
    }
    await changeTray(false);
    if (!ref.mounted) return;
    _trackSubscription(process.stdout.listen((data) {
      final text = TextUtils.stdDecode(data, true);
      addOutput(text);
    }));
  }

  static Future<void> endAlistProcess() async {
    if (Platform.isWindows) {
      await Process.start('taskkill', ['/f', '/im', 'alist.exe']);
    } else {
      await Process.start('pkill', ['alist']);
    }
  }

  Future<void> genRandomPwd() async {
    final workDir = _workDir;
    final Process alistAdmin;
    if (Platform.isWindows) {
      alistAdmin = await Process.start(
        '$workDir\\alist.exe',
        ['admin', 'random'],
        workingDirectory: workDir,
      );
    } else {
      alistAdmin = await Process.start(
        '$workDir/alist',
        ['admin', 'random'],
        workingDirectory: workDir,
      );
    }
    _trackSubscription(alistAdmin.stderr.listen((data) {
      final text = TextUtils.stdDecode(data, false);
      if (text.contains('password:')) {
        final password = text.split('password:')[1].trim();
        addOutput(password);
      }
      addOutput(text);
    }));
  }

  Future<void> getAlistCurrentVersion({required bool addToOutput}) async {
    final workDir = _workDir;
    try {
      final Process alistVersion;
      if (Platform.isWindows) {
        alistVersion = await Process.start(
          '$workDir\\alist.exe',
          ['version'],
          workingDirectory: workDir,
        );
      } else {
        alistVersion = await Process.start(
          '$workDir/alist',
          ['version'],
          workingDirectory: workDir,
        );
      }
      _trackSubscription(alistVersion.stdout.listen((data) {
        if (!ref.mounted) return;
        final text = TextUtils.stdDecode(data, false);
        if (text.contains('Version')) {
          final versionInfo = text
              .split('Go Version:')[1]
              .split('Version:')[1]
              .trim()
              .split('\n')[0]
              .trim();
          final arch = text
              .split('Go Version:')[1]
              .trim()
              .split('\n')[0]
              .trim()
              .split('/')
              .last;
          state = state.copyWith(
            currentVersion: versionInfo,
            alistArchitecture: arch,
          );
        }
        if (addToOutput) {
          addOutput(text);
        }
      }));
    } on ProcessException catch (e) {
      _logger.e('Error: ${e.message}');
    }
  }

  Future<void> installAlist(String downloadLink) async {
    final workDir = _workDir;
    state = state.copyWith(upgradeStatus: UpgradeStatus.installing);
    try {
      final targetArchiveFile = '$workDir/alistnew.zip';
      await _dio.download(downloadLink, targetArchiveFile);
      FileHelper.unzipFile(targetArchiveFile, workDir);
      await File(targetArchiveFile).delete();
      if (!ref.mounted) return;
      await getAlistCurrentVersion(addToOutput: false);
      if (!ref.mounted) return;
      state = state.copyWith(upgradeStatus: UpgradeStatus.complete);
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(upgradeStatus: UpgradeStatus.idle);
      }
      rethrow;
    }
  }

  Future<void> upgradeAlist(String downloadLink) async {
    final workDir = _workDir;
    state = state.copyWith(upgradeStatus: UpgradeStatus.installing);
    try {
      final targetArchiveFile = '$workDir/alistnew.zip';
      final backupFolder = '$workDir/.old';
      final currentAlist =
          Platform.isWindows ? '$workDir/alist.exe' : '$workDir/alist';
      final backupFile = Platform.isWindows
          ? '$backupFolder/alist-${state.currentVersion}.exe'
          : '$backupFolder/alist-${state.currentVersion}';

      await _dio.download(downloadLink, targetArchiveFile);
      await endAlist();
      if (!await Directory(backupFolder).exists()) {
        await Directory(backupFolder).create();
      }
      if (await File(backupFile).exists()) {
        await File(backupFile).delete();
      }
      await File(currentAlist).rename(backupFile);
      FileHelper.unzipFile(targetArchiveFile, workDir);
      // if openlist rename it to alist
      if (Platform.isWindows) {
        if (await File('$workDir/openlist.exe').exists()) {
          await File('$workDir/openlist.exe').rename('$workDir/alist.exe');
        }
      } else {
        if (await File('$workDir/openlist').exists()) {
          await File('$workDir/openlist').rename('$workDir/alist');
        }
      }
      await File(targetArchiveFile).delete();
      if (!ref.mounted) return;
      await getAlistCurrentVersion(addToOutput: false);
      if (!ref.mounted) return;
      state = state.copyWith(upgradeStatus: UpgradeStatus.complete);
      await startAlist();
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(upgradeStatus: UpgradeStatus.idle);
      }
      rethrow;
    }
  }
}

class AlistLatestReleaseNotifier extends AsyncNotifier<ReleaseInfo?> {
  @override
  FutureOr<ReleaseInfo?> build() => null;

  Future<void> fetch() async {
    state = const AsyncLoading();
    final platformKey = Platform.isWindows
        ? 'windows'
        : (Platform.isMacOS ? 'darwin' : 'linux');
    final result = await AsyncValue.guard(() async {
      final release = await ReleaseInfo.fetchLatestFromGitHub(
        repo: 'OpenListTeam/OpenList',
        platformKey: platformKey,
      );
      if (ref.mounted && ref.read(alistProvider).currentVersion == 'v1.0.0') {
        unawaited(ref
            .read(alistProvider.notifier)
            .getAlistCurrentVersion(addToOutput: false));
      }
      return release;
    });
    if (!ref.mounted) return;
    state = result;
  }
}
