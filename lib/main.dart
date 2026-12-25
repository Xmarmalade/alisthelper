import 'dart:io';

import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/app_arguments_provider.dart';
import 'package:alisthelper/provider/persistence_provider.dart';
import 'package:alisthelper/provider/rclone_provider.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/theme.dart';
import 'package:alisthelper/utils/init.dart';
import 'package:alisthelper/utils/native/tray_helper.dart';
import 'package:alisthelper/utils/native/tray_manager.dart';
import 'package:alisthelper/utils/native/window_watcher.dart';
import 'package:alisthelper/widgets/pages/home.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main(List<String> args) async {
  final persistenceService = await preInit(args);

  runApp(ProviderScope(overrides: [
    persistenceProvider.overrideWithValue(persistenceService),
    appArgumentsProvider.overrideWithValue(args),
  ], child: TranslationProvider(child: const MyApp())));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (themeMode, themeColor) = ref.watch(
      settingsProvider.select((s) => (s.themeMode, s.themeColor)),
    );
    return TrayWatcher(
      child: WindowWatcher(
        onClose: () async {
          try {
            if (ref.read(settingsProvider).minimizeToTray) {
              await hideToTray();
            } else {
              await ref.read(alistProvider.notifier).endAlist();
              await ref.read(rcloneProvider.notifier).endRclone();
              exit(0);
            }
          } catch (e) {
            debugPrint(e.toString());
          }
        },
        child: MaterialApp(
          title: 'Alist Helper',
          locale: TranslationProvider.of(context).flutterLocale,
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: themeMode,
          theme: AlistHelperTheme(themeColor).lightThemeData,
          darkTheme: AlistHelperTheme(themeColor).darkThemeData,
          home: const Home(),
        ),
      ),
    );
  }
}
