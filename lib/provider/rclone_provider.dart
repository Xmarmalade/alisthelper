import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:alisthelper/model/rclone_state.dart';
import 'package:alisthelper/model/virtual_disk_state.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/persistence_provider.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/utils/textutils.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

/// **IMPORTANT NOTE**:
///
/// The http package will add `charset=utf-8` in content-type header by default.
/// This will cause the rclone server to return a 400 error.
/// Use [Dio] instead of http package.
/// https://github.com/dart-lang/http/issues/184

final rcloneProvider =
    NotifierProvider<RcloneNotifier, RcloneState>(RcloneNotifier.new);

class RcloneNotifier extends Notifier<RcloneState> {
  final Dio _dio = Dio();
  final Logger _logger = Logger();
  final Set<StreamSubscription<List<int>>> _subscriptions = {};

  @override
  RcloneState build() {
    ref.onDispose(() {
      for (final sub in _subscriptions) {
        unawaited(sub.cancel());
      }
      _subscriptions.clear();
      _dio.close();
    });

    final persistence = ref.read(persistenceProvider);
    final vdisks = persistence
        .getVdisks()
        .map((e) => VirtualDiskState.fromJson(jsonDecode(e)))
        .toList();
    return RcloneState(vdList: vdisks);
  }

  void _trackSubscription(StreamSubscription<List<int>> sub) {
    _subscriptions.add(sub);
    sub.onDone(() => _subscriptions.remove(sub));
  }

  String get _rcloneDirectory => ref.read(settingsProvider).rcloneDirectory;
  List<String> get _rcloneArgs => ref.read(settingsProvider).rcloneArgs;
  String get _webdavAccount => ref.read(settingsProvider).webdavAccount;

  Options get _requestOptions {
    final rcloneAuth = TextUtils.encodeCredentials(_rcloneArgs);
    return Options(
      headers: {
        'Authorization': 'Basic $rcloneAuth',
        'Content-Type': 'application/json',
      },
    );
  }

  Future<void> fetchAlistToken() async {
    final alistUrl = ref.read(alistProvider).url;
    final credentials = TextUtils.accountParser(_webdavAccount);
    final response = await _dio.post(
      '$alistUrl/api/auth/login',
      data: {
        'username': credentials[0],
        'password': credentials[1],
        'otp_code': '',
      },
    );
    if (!ref.mounted) return;
    if (response.statusCode == 200) {
      final token = response.data['data']['token'] as String;
      state = state.copyWith(alistToken: token);
    }
  }

  Future<void> fetchAlistRootPath() async {
    final alistUrl = ref.read(alistProvider).url;

    if (state.alistToken.isEmpty) {
      await fetchAlistToken();
    }
    if (!ref.mounted) return;

    final response = await _dio.post(
      '$alistUrl/api/fs/list',
      data: {
        'path': '/',
        'password': '',
        'page': 1,
        'per_page': 0,
        'refresh': false,
      },
      options: Options(headers: {
        'Authorization': state.alistToken,
      }),
    );
    if (!ref.mounted) return;

    if (response.statusCode == 200) {
      final List<dynamic> contents =
          response.data['data']['content'] as List<dynamic>;
      final alistRoot = contents.map((e) => e['name'] as String).toList();
      state = state.copyWith(alistRoot: alistRoot);
    }
  }

  void toggleMount(VirtualDiskState vd) {
    final updatedVd = vd.isMounted
        ? vd.copyWith(isMounted: false)
        : vd.copyWith(isMounted: true);
    if (vd.isMounted) {
      unmountRemote(vd);
    } else {
      mountRemote(vd);
    }
    state = state.copyWith(
      vdList: [
        for (final item in state.vdList)
          if (item.name == vd.name) updatedVd else item,
      ],
    );
  }

  void add(VirtualDiskState vd) {
    final updatedList = [...state.vdList, vd];
    state = state.copyWith(vdList: updatedList);
    addRemote(vd);
    saveVdisks(updatedList);
    syncMount();
  }

  void modify(VirtualDiskState vd) {
    final index = state.vdList.indexWhere((element) => element.name == vd.name);
    if (index == -1) return;
    final existing = state.vdList[index];
    if (existing.isMounted) {
      unmountRemote(existing);
    }
    final updatedList = [
      for (final item in state.vdList)
        if (item.name == vd.name) vd else item,
    ];
    state = state.copyWith(vdList: updatedList);
    saveVdisks(updatedList);
    syncMount();
  }

  Future<void> saveVdisks([List<VirtualDiskState>? vdisks]) async {
    final listToSave = (vdisks ?? state.vdList)
        .map((e) => e.copyWith(isMounted: false))
        .toList();
    await ref
        .read(persistenceProvider)
        .setVdisks(listToSave.map((e) => jsonEncode(e.toJson())).toList());
  }

  void deleteSpecific(VirtualDiskState vd) {
    final updatedList =
        state.vdList.where((element) => element != vd).toList();
    state = state.copyWith(vdList: updatedList);
    deleteRemote(vd);
    saveVdisks(updatedList);
  }

  Future<void> syncRemote() async {
    final response = await _dio.post(
      '${state.url}/config/listremotes',
      data: jsonEncode({}),
      options: _requestOptions,
    );
    if (!ref.mounted) return;

    if (response.statusCode == 200 && response.data['remotes'] != null) {
      final remotes = (response.data['remotes'] as List<dynamic>)
          .map<String>((e) => e.toString())
          .toList();
      state = state.copyWith(remoteList: remotes);

      for (final remote in remotes) {
        if (!state.vdList.any((element) => element.name == remote)) {
          debugPrint('Extra remote: $remote');
          deleteRemote(VirtualDiskState(name: remote));
        }
      }
    }
  }

  Future<void> addRemote(VirtualDiskState vd) async {
    final credentials = TextUtils.accountParser(_webdavAccount);
    final alistUrl = ref.read(alistProvider).url;

    final response = await _dio.post(
      '${state.url}/config/create',
      data: jsonEncode({
        'parameters': {
          'url': '$alistUrl/dav/${vd.path}',
          'vendor': vd.name,
          'user': credentials[0],
          'pass': credentials[1],
        },
        'name': vd.name,
        'type': 'webdav',
      }),
      options: _requestOptions,
    );
    if (!ref.mounted) return;

    if (response.statusCode == 200) {
      await syncRemote();
    }
  }

  Future<void> deleteRemote(VirtualDiskState vd) async {
    final response = await _dio.post(
      '${state.url}/config/delete',
      data: jsonEncode({'name': vd.name}),
      options: _requestOptions,
    );
    if (!ref.mounted) return;

    if (response.statusCode == 200) {
      await syncRemote();
    }
  }

  Future<void> mountRemote(VirtualDiskState vd) async {
    var cacheMode = 0;
    for (final flag in vd.extraFlags) {
      if (flag.contains('--vfs-cache-mode')) {
        switch (flag.split(' ').last) {
          case 'minimal':
            cacheMode = 1;
          case 'writes':
            cacheMode = 2;
          case 'full':
            cacheMode = 3;
        }
      }
    }
    if (!vd.isMounted) {
      final mountPointOS =
          Platform.isLinux ? vd.mountPoint : '${vd.mountPoint}:';
      await _dio.post(
        '${state.url}/mount/mount',
        data: jsonEncode({
          'fs': '${vd.name}:',
          'mountPoint': mountPointOS,
          'mountType': '',
          'vfsOpt': {
            'CacheMode': cacheMode,
          },
          'mountOpt': {
            'ExtraFlags': vd.extraFlags,
            'ExtraOptions': [],
            'VolumeName': vd.name.toUpperCase(),
          },
        }),
        options: _requestOptions,
      );
    }
  }

  Future<void> unmountRemote(VirtualDiskState vd) async {
    if (vd.isMounted) {
      final mountPointOS =
          Platform.isLinux ? vd.mountPoint : '${vd.mountPoint}:';
      await _dio.post(
        '${state.url}/mount/unmount',
        data: jsonEncode({'mountPoint': mountPointOS}),
        options: _requestOptions,
      );
    }
  }

  Future<void> syncMount() async {
    final response = await _dio.post(
      '${state.url}/mount/listmounts',
      options: _requestOptions,
      data: jsonEncode({}),
    );
    if (!ref.mounted) return;

    if (response.statusCode == 200) {
      final List<dynamic> ls = response.data['mountPoints'] as List<dynamic>;
      final updatedList = state.vdList.map((vd) {
        final mounted = ls.any((element) => element['Fs'] == '${vd.name}:');
        return vd.copyWith(isMounted: mounted);
      }).toList();
      state = state.copyWith(vdList: updatedList);
    }
  }

  /// Mount all vdisks if their autoMount is true.
  Future<void> mount() async {
    for (final vd in state.vdList) {
      if (vd.autoMount) {
        toggleMount(vd);
      }
    }
  }

  // **************************************************************************
  // Rclone
  // **************************************************************************

  void addOutput(String text) {
    if (!ref.mounted) return;
    var url = state.url;
    var isRunning = state.isRunning;
    if (text.contains('Serving remote control on')) {
      var normalized = text;
      if (normalized.contains('FATA')) {
        normalized = normalized.split('FATA')[0].trim();
      }
      final parts = normalized.split('http://127.0.0.1:');
      if (parts.length > 1) {
        final port = parts[1].trim().split('/')[0].trim();
        url = 'http://localhost:$port';
        isRunning = true;
      }
    }
    state = state.copyWith(
      output: [...state.output, text],
      url: url,
      isRunning: isRunning,
    );
  }

  Future<void> startRclone() async {
    final rcloneDirectory = _rcloneDirectory;
    final rcloneArgs = _rcloneArgs;

    try {
      final Process process;
      if (Platform.isWindows) {
        process = await Process.start(
          '$rcloneDirectory\\rclone.exe',
          rcloneArgs,
          workingDirectory: rcloneDirectory,
        );
      } else {
        process = await Process.start(
          '$rcloneDirectory/rclone',
          rcloneArgs,
          workingDirectory: rcloneDirectory,
        );
      }
      if (!ref.mounted) return;
      state = state.copyWith(isRunning: true);
      _trackSubscription(process.stdout.listen((data) {
        final text = TextUtils.stdDecode(data, false);
        addOutput(text);
      }));
      _trackSubscription(process.stderr.listen((data) {
        final text = TextUtils.stdDecode(data, false);
        addOutput(text);
      }));
    } on Exception catch (e) {
      addOutput(e.toString());
    }

    unawaited(syncRemote());
    unawaited(fetchAlistRootPath());
    unawaited(mount());
  }

  Future<void> endRclone() async {
    if (!ref.mounted) return;
    final unmountedVdisks =
        state.vdList.map((e) => e.copyWith(isMounted: false)).toList();
    state = state.copyWith(vdList: unmountedVdisks, isRunning: false);

    final Process process;
    if (Platform.isWindows) {
      process = await Process.start('taskkill', ['/f', '/im', 'rclone.exe']);
    } else {
      process = await Process.start('pkill', ['rclone']);
    }
    if (!ref.mounted) return;
    _trackSubscription(process.stdout.listen((data) {
      final text = TextUtils.stdDecode(data, true);
      addOutput(text);
    }));
  }

  Future<void> getRcloneInfo() async {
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
        final text = TextUtils.stdDecode(data, false);
        addOutput(text);
      }));
      _trackSubscription(process.stderr.listen((data) {
        final text = TextUtils.stdDecode(data, false);
        addOutput(text);
      }));
    } on ProcessException catch (e) {
      _logger.e('ProcessException: ${e.message}');
    }
  }

  static Future<void> endRcloneProcess() async {
    if (Platform.isWindows) {
      await Process.start('taskkill', ['/f', '/im', 'rclone.exe']);
    } else {
      await Process.start('pkill', ['rclone']);
    }
  }
}
