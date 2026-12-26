import 'dart:io';

import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/model/release_info.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/provider/updater_provider.dart';
import 'package:alisthelper/widgets/choose_alist_package.dart';
import 'package:alisthelper/widgets/choose_rclone_package.dart';
import 'package:alisthelper/widgets/pages/about_page.dart';
import 'package:alisthelper/widgets/pages/language_page.dart';
import 'package:alisthelper/widgets/responsive_builder.dart';
import 'package:alisthelper/widgets/theme_tile.dart';
import 'package:alisthelper/widgets/working_directory_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class FirstLaunchPage extends StatelessWidget {
  const FirstLaunchPage({super.key, required this.sizingInformation});
  final SizingInformation sizingInformation;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: (sizingInformation.isDesktop
          ? null
          : AppBar(
              title: const Text('Welcome to Alist Helper!'),
            )),
      body: const FirstLaunchBody(),
    );
  }
}

class FirstLaunchBody extends ConsumerWidget {
  const FirstLaunchBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final workingDirectory = ref.watch(
      settingsProvider.select((s) => s.workingDirectory),
    );
    final alistUpgradeStatus = ref.watch(
      alistProvider.select((s) => s.upgradeStatus),
    );
    final rcloneUpgradeStatus = ref.watch(
      updaterProvider.select((s) => s.upgradeStatus),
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
                  title: Text(t.firstLaunch.intro,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(t.firstLaunch.about),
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
            Card(
              margin: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: Column(children: [
                ListTile(
                    title: Text(t.firstLaunch.chooseTheme,
                        style: Theme.of(context).textTheme.titleMedium)),
                const ChangeThemeModeTile(),
                const ChangeThemeColorTile(),
                ListTile(
                  title: Text(t.settings.interfaceSettings.language),
                  leading: Icon(
                    Icons.language_rounded,
                    color: Theme.of(context).colorScheme.primary,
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
                    title: Text(t.firstLaunch.chooseDirectory,
                        style: Theme.of(context).textTheme.titleMedium)),
                Platform.isWindows
                    ? ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: Text(t.firstLaunch.autoInstall(name: 'Alist')),
                        trailing: alistUpgradeStatus == UpgradeStatus.installing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.arrow_forward_ios_rounded),
                        onTap: () async {
                          try {
                            final Directory dir =
                                await getApplicationSupportDirectory();
                            await ref
                                .read(settingsProvider.notifier)
                                .setWorkingDirectory('${dir.path}\\bin');
                            if (context.mounted) {
                              showDialog(
                                  context: context,
                                  builder: (context) {
                                    return const ChooseAlistPackage(
                                        isUpgrade: false);
                                  });
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())));
                            }
                          }
                        },
                      )
                    : Container(),
                Platform.isWindows
                    ? ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: Text(t.firstLaunch.autoInstall(name: 'Rclone')),
                        trailing: rcloneUpgradeStatus == UpgradeStatus.installing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.arrow_forward_ios_rounded),
                        onTap: () async {
                          try {
                            final Directory dir =
                                await getApplicationSupportDirectory();
                            final rcloneDir = '${dir.path}\\bin';
                            await ref
                                .read(settingsProvider.notifier)
                                .setRcloneDirectory(rcloneDir);

                            Logger().d('Rclone directory: $rcloneDir');
                            if (context.mounted) {
                              showDialog(
                                  context: context,
                                  builder: (context) {
                                    return const ChooseRclonePackage(
                                        isUpgrade: false);
                                  });
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())));
                            }
                          }
                        },
                      )
                    : Container(),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(t.firstLaunch.getAlist),
                  trailing: const Icon(Icons.open_in_browser),
                  onTap: () async {
                    await launchUrl(
                        Uri.parse(
                            'https://alist.nn.ci/zh/guide/install/manual.html'),
                        mode: LaunchMode.externalApplication);
                  },
                ),
                const WorkingDirectoryTile(),
              ]),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.all(10),
                child: FilledButton(
                  onPressed: workingDirectory.isNotEmpty
                      ? () {
                          ref
                              .read(settingsProvider.notifier)
                              .setFirstRun(false);
                        }
                      : null,
                  child: Text(t.firstLaunch.finish),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
