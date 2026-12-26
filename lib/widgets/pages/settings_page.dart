import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/widgets/alist_args_tile.dart';
import 'package:alisthelper/widgets/pages/about_page.dart';
import 'package:alisthelper/widgets/pages/language_page.dart';
import 'package:alisthelper/widgets/pages/upgrade_page.dart';
import 'package:alisthelper/widgets/proxy_tile.dart';
import 'package:alisthelper/widgets/rclone_account.dart';
import 'package:alisthelper/widgets/responsive_builder.dart';
import 'package:alisthelper/widgets/theme_tile.dart';
import 'package:alisthelper/widgets/toggle_tile.dart';
import 'package:alisthelper/widgets/working_directory_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.sizingInformation});
  final SizingInformation sizingInformation;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: (sizingInformation.isDesktop
          ? null
          : AppBar(
              title: Text(t.tabs.settings,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            )),
      body: const SettingsTab(),
    );
  }
}

class SettingsTab extends ConsumerWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final (
      themeColor,
      saveWindowPlacement,
      minimizeToTray,
      autoStart,
      autoStartLaunchMinimized,
      autoStartAlist,
      autoStartRclone,
      startAfterAlist,
    ) = ref.watch(
      settingsProvider.select((s) => (
            s.themeColor,
            s.saveWindowPlacement,
            s.minimizeToTray,
            s.autoStart,
            s.autoStartLaunchMinimized,
            s.autoStartAlist,
            s.autoStartRclone,
            s.startAfterAlist,
          )),
    );

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          children: [
            Card(
              margin: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Column(children: [
                ListTile(
                    title: Text(t.settings.interfaceSettings.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 18))),
                const ChangeThemeModeTile(),
                const ChangeThemeColorTile(),
                ListTile(
                  title: Text(t.settings.interfaceSettings.language),
                  leading: Icon(
                    Icons.language_rounded,
                    color: themeColor,
                  ),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const LanguagePage())),
                ),
                Container(height: 10)
              ]),
            ),
            Card(
              margin: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: Column(children: [
                ListTile(
                    title: Text(t.settings.alistHelperSettings.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 18))),
                CustomToggleTile(
                  value: saveWindowPlacement,
                  onToggled: (value) => ref
                      .read(settingsProvider.notifier)
                      .setSaveWindowPlacement(value),
                  title:
                      t.settings.alistHelperSettings.saveWindowPlacement.title,
                  subtitle: t.settings.alistHelperSettings.saveWindowPlacement
                      .description,
                ),
                CustomToggleTile(
                  value: minimizeToTray,
                  onToggled: (value) => ref
                      .read(settingsProvider.notifier)
                      .setMinimizeToTray(value),
                  title: t.settings.alistHelperSettings.minimizeToTray.title,
                  subtitle:
                      t.settings.alistHelperSettings.minimizeToTray.description,
                ),
                CustomToggleTile(
                  value: autoStart,
                  onToggled: (value) =>
                      ref.read(settingsProvider.notifier).setAutoStart(value),
                  title: t.settings.alistHelperSettings.autoStart.title,
                  subtitle:
                      t.settings.alistHelperSettings.autoStart.description,
                ),
                CustomToggleTile(
                  value: autoStartLaunchMinimized,
                  onToggled: (value) => ref
                      .read(settingsProvider.notifier)
                      .setAutoStartLaunchMinimized(value),
                  title: t.settings.alistHelperSettings.autoStartLaunchMinimized
                      .title,
                  subtitle: t.settings.alistHelperSettings
                      .autoStartLaunchMinimized.description,
                ),
                Container(height: 10)
              ]),
            ),
            Card(
              margin: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: Column(children: [
                ListTile(
                    title: Text(t.settings.alistSettings.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 18))),
                CustomToggleTile(
                  value: autoStartAlist,
                  onToggled: (value) => ref
                      .read(settingsProvider.notifier)
                      .setAutoStartAlist(value),
                  title: t.settings.alistSettings.autoStartAlist.title,
                  subtitle: t.settings.alistSettings.autoStartAlist.description,
                ),
                const WorkingDirectoryTile(),
                const ProxyTile(),
                const AlistArgsTile(),
                Container(height: 10)
              ]),
            ),
            Card(
              margin: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: Column(children: [
                ListTile(
                    title: Text(t.settings.rcloneSettings.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 18))),
                CustomToggleTile(
                  value: autoStartRclone,
                  onToggled: (value) => ref
                      .read(settingsProvider.notifier)
                      .setAutoStartRclone(value),
                  title: t.settings.rcloneSettings.autoStartAlist.title,
                  subtitle:
                      t.settings.rcloneSettings.autoStartAlist.description,
                ),
                CustomToggleTile(
                  value: startAfterAlist,
                  onToggled: (value) => ref
                      .read(settingsProvider.notifier)
                      .setStartAfterAlist(value),
                  title: t.settings.rcloneSettings.startAfterAlist.title,
                  subtitle:
                      t.settings.rcloneSettings.startAfterAlist.description,
                ),
                const RcloneDirectoryTile(),
                const RcloneArgsTile(),
                const RcloneMountAccountTile(),
                Container(height: 10)
              ]),
            ),
            Card(
              margin: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(children: [
                ListTile(
                  title: Text(t.settings.others.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 18)),
                ),
                ListTile(
                  title: Text(t.settings.others.checkForUpdates),
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const UpgradePage()));
                  },
                ),
                ListTile(
                  title: Text(t.settings.others.about),
                  onTap: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const AboutPage()));
                  },
                ),
                Container(height: 10)
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
