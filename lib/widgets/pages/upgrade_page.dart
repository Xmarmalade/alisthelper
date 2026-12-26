import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/model/release_info.dart';
import 'package:alisthelper/provider/alist_helper_provider.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/updater_provider.dart';
import 'package:alisthelper/utils/textutils.dart';
import 'package:alisthelper/widgets/choose_alist_package.dart';
import 'package:alisthelper/widgets/choose_rclone_package.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class UpgradePage extends ConsumerWidget {
  const UpgradePage({super.key});

  void _showErrorSnackBar(BuildContext context, Object error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: error
              .toString()
              .split('\n')
              .map((message) => Text(message, maxLines: 5))
              .toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    ref.listen<AsyncValue<ReleaseInfo?>>(alistLatestReleaseProvider, (_, next) {
      if (next.hasError) {
        _showErrorSnackBar(context, next.error!);
      }
    });
    ref.listen<AsyncValue<ReleaseInfo?>>(alistHelperLatestReleaseProvider,
        (_, next) {
      if (next.hasError) {
        _showErrorSnackBar(context, next.error!);
      }
    });
    ref.listen<AsyncValue<ReleaseInfo?>>(rcloneLatestReleaseProvider,
        (_, next) {
      if (next.hasError) {
        _showErrorSnackBar(context, next.error!);
      }
    });

    final alistCurrentVersion = ref.watch(
      alistProvider.select((s) => s.currentVersion),
    );
    final alistReleaseAsync = ref.watch(alistLatestReleaseProvider);
    final alistLatestVersion = alistReleaseAsync.value?.tagName;

    final alistHelperCurrentVersion = ref.watch(
      ahProvider.select((s) => s.currentVersion),
    );
    final alistHelperReleaseAsync = ref.watch(alistHelperLatestReleaseProvider);
    final alistHelperLatestVersion = alistHelperReleaseAsync.value?.tagName;

    final rcloneCurrentVersion = ref.watch(
      updaterProvider.select((s) => s.rcloneCurrentVersion),
    );
    final rcloneReleaseAsync = ref.watch(rcloneLatestReleaseProvider);
    final rcloneLatestVersion = rcloneReleaseAsync.value?.tagName;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.upgrade.upgrade,
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Center(
        child: Container(
          alignment: Alignment.center,
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            children: [
              // Alist Version
              Card(
                margin: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Column(children: [
                  ListTile(
                    title: Text(t.upgrade.alistVersion.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 18)),
                  ),
                  ListTile(
                    title: Text(t.upgrade.alistVersion.currentVersion),
                    subtitle: Text(alistCurrentVersion),
                    trailing: IconButton.filledTonal(
                      tooltip: 'Releases',
                      onPressed: () async {
                        await launchUrl(Uri.parse(
                            'https://github.com/OpenListTeam/OpenList/releases'));
                      },
                      icon: const Icon(Icons.open_in_new),
                    ),
                  ),
                  ListTile(
                    title: Text(t.upgrade.alistVersion.latestVersion),
                    subtitle: Text(
                      alistLatestVersion ?? t.upgrade.clickToCheck,
                    ),
                    trailing: IconButton.filledTonal(
                      tooltip: t.upgrade.clickToCheck,
                      onPressed: alistReleaseAsync.isLoading
                          ? null
                          : () => ref
                              .read(alistLatestReleaseProvider.notifier)
                              .fetch(),
                      icon: alistReleaseAsync.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh),
                    ),
                  ),
                  ListTile(
                    title: Text(t.upgrade.upgrade),
                    subtitle: Text(
                      alistLatestVersion == null
                          ? t.upgrade.checkFirst
                          : (TextUtils.isNewVersion(
                                  alistCurrentVersion, alistLatestVersion)
                              ? t.upgrade.canUpgrade
                              : t.upgrade.noUpgrade),
                    ),
                    trailing: UpgradeAlistButton(
                      currentVersion: alistCurrentVersion,
                      latestVersion: alistLatestVersion,
                    ),
                  ),
                  Container(height: 10)
                ]),
              ),
              // Alist Helper Version
              Card(
                margin: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Column(children: [
                  ListTile(
                    title: Text(t.upgrade.alistHelperVersion.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 18)),
                  ),
                  ListTile(
                    title: Text(t.upgrade.alistHelperVersion.currentVersion),
                    subtitle: Text(alistHelperCurrentVersion),
                    trailing: IconButton.filledTonal(
                      tooltip: 'Releases',
                      onPressed: () async {
                        await launchUrl(Uri.parse(
                            'https://github.com/Xmarmalade/alisthelper/releases'));
                      },
                      icon: const Icon(Icons.open_in_new),
                    ),
                  ),
                  ListTile(
                    title: Text(t.upgrade.alistHelperVersion.latestVersion),
                    subtitle: Text(
                      alistHelperLatestVersion ?? t.upgrade.clickToCheck,
                    ),
                    trailing: IconButton.filledTonal(
                      tooltip: t.upgrade.clickToCheck,
                      onPressed: alistHelperReleaseAsync.isLoading
                          ? null
                          : () => ref
                              .read(alistHelperLatestReleaseProvider.notifier)
                              .fetch(),
                      icon: alistHelperReleaseAsync.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh),
                    ),
                  ),
                  ListTile(
                    title: Text(t.upgrade.upgrade),
                    subtitle: Text(
                      alistHelperLatestVersion == null
                          ? t.upgrade.checkFirst
                          : (TextUtils.isNewVersion(alistHelperCurrentVersion,
                                  alistHelperLatestVersion)
                              ? t.upgrade.canUpgrade
                              : t.upgrade.noUpgrade),
                    ),
                    trailing: IconButton.filledTonal(
                      tooltip: t.upgrade.upgrade,
                      onPressed: (alistHelperLatestVersion != null &&
                              TextUtils.isNewVersion(alistHelperCurrentVersion,
                                  alistHelperLatestVersion))
                          ? () async {
                              await launchUrl(Uri.parse(
                                  'https://github.com/Xmarmalade/alisthelper/releases/latest'));
                            }
                          : null,
                      icon: const Icon(Icons.open_in_browser_outlined),
                    ),
                  ),
                  Container(height: 10)
                ]),
              ),
              // Rclone Version
              Card(
                margin: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Column(children: [
                  ListTile(
                    title: Text(t.upgrade.rcloneVersion.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 18)),
                  ),
                  ListTile(
                    title: Text(t.upgrade.rcloneVersion.currentVersion),
                    subtitle: Text(rcloneCurrentVersion),
                    trailing: IconButton.filledTonal(
                      tooltip: 'Releases',
                      onPressed: () async {
                        await launchUrl(Uri.parse(
                            'https://github.com/rclone/rclone/releases'));
                      },
                      icon: const Icon(Icons.open_in_new),
                    ),
                  ),
                  ListTile(
                    title: Text(t.upgrade.rcloneVersion.latestVersion),
                    subtitle: Text(
                      rcloneLatestVersion ?? t.upgrade.clickToCheck,
                    ),
                    trailing: IconButton.filledTonal(
                      tooltip: t.upgrade.clickToCheck,
                      onPressed: rcloneReleaseAsync.isLoading
                          ? null
                          : () async {
                              await ref
                                  .read(updaterProvider.notifier)
                                  .getRcloneCurrentVersion();
                              await ref
                                  .read(rcloneLatestReleaseProvider.notifier)
                                  .fetch();
                            },
                      icon: rcloneReleaseAsync.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh),
                    ),
                  ),
                  ListTile(
                    title: Text(t.upgrade.upgrade),
                    subtitle: Text(
                      rcloneLatestVersion == null
                          ? t.upgrade.checkFirst
                          : (TextUtils.isNewVersion(
                                  rcloneCurrentVersion, rcloneLatestVersion)
                              ? t.upgrade.canUpgrade
                              : t.upgrade.noUpgrade),
                    ),
                    trailing: UpgradeButton(
                      currentVersion: rcloneCurrentVersion,
                      latestVersion: rcloneLatestVersion,
                    ),
                  ),
                  Container(height: 10)
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UpgradeButton extends StatelessWidget {
  const UpgradeButton({
    super.key,
    required this.currentVersion,
    required this.latestVersion,
  });

  final String currentVersion;
  final String? latestVersion;

  @override
  Widget build(BuildContext context) {
    final canUpgrade = latestVersion != null &&
        TextUtils.isNewVersion(currentVersion, latestVersion!);
    return IconButton.filledTonal(
      tooltip: context.t.upgrade.upgrade,
      onPressed: canUpgrade
          ? () => showDialog(
              context: context,
              builder: (context) {
                return const ChooseRclonePackage(isUpgrade: true);
              })
          : null,
      icon: const Icon(Icons.file_download_outlined),
    );
  }
}

class UpgradeAlistButton extends StatelessWidget {
  const UpgradeAlistButton({
    super.key,
    required this.currentVersion,
    required this.latestVersion,
  });

  final String currentVersion;
  final String? latestVersion;

  @override
  Widget build(BuildContext context) {
    final canUpgrade = latestVersion != null &&
        TextUtils.isNewVersion(currentVersion, latestVersion!);
    return IconButton.filledTonal(
      tooltip: context.t.upgrade.upgrade,
      onPressed: canUpgrade
          ? () => showDialog(
              context: context,
              builder: (context) {
                return const ChooseAlistPackage(isUpgrade: true);
              })
          : null,
      icon: const Icon(Icons.file_download_outlined),
    );
  }
}
