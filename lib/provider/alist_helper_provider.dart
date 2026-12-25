import 'dart:async';
import 'dart:io';

import 'package:alisthelper/model/alist_helper_state.dart';
import 'package:alisthelper/model/release_info.dart';
import 'package:alisthelper/provider/persistence_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final ahProvider = NotifierProvider<AlistHelperNotifier, AlistHelperState>(
    AlistHelperNotifier.new);

final alistHelperLatestReleaseProvider =
    AsyncNotifierProvider<AlistHelperLatestReleaseNotifier, ReleaseInfo?>(
        AlistHelperLatestReleaseNotifier.new);

class AlistHelperNotifier extends Notifier<AlistHelperState> {
  @override
  AlistHelperState build() {
    final persistenceService = ref.watch(persistenceProvider);
    return AlistHelperState(
      currentVersion: persistenceService.getAlistHelperVersion(),
    );
  }
}

class AlistHelperLatestReleaseNotifier extends AsyncNotifier<ReleaseInfo?> {
  @override
  FutureOr<ReleaseInfo?> build() => null;

  Future<void> fetch() async {
    state = const AsyncLoading();
    final platformKey = Platform.isWindows
        ? 'windows'
        : (Platform.isMacOS ? 'macos' : 'linux');
    final result = await AsyncValue.guard(
      () => ReleaseInfo.fetchLatestFromGitHub(
        repo: 'Xmarmalade/alisthelper',
        platformKey: platformKey,
      ),
    );
    if (!ref.mounted) return;
    state = result;
  }
}
