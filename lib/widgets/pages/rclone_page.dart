import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/model/virtual_disk_state.dart';
import 'package:alisthelper/provider/rclone_provider.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/utils/rclone_option_utils.dart';
import 'package:alisthelper/widgets/add_new_vdisk.dart';
import 'package:alisthelper/widgets/button_card.dart';
import 'package:alisthelper/widgets/responsive_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class RclonePage extends ConsumerWidget {
  final SizingInformation sizingInformation;

  const RclonePage({super.key, required this.sizingInformation});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final (rcloneDirectory, webdavAccount) = ref.watch(
      settingsProvider.select((s) => (s.rcloneDirectory, s.webdavAccount)),
    );
    final vdList = ref.watch(rcloneProvider.select((s) => s.vdList));
    final String message;

    if (rcloneDirectory == '' && webdavAccount == '') {
      message =
          '${t.settings.rcloneSettings.rcloneDirNotSet}\n${t.settings.rcloneSettings.rcloneWebdavNotSet}';
    } else if (rcloneDirectory == '') {
      message = t.settings.rcloneSettings.rcloneDirNotSet;
    } else if (webdavAccount == '') {
      message = t.settings.rcloneSettings.rcloneWebdavNotSet;
    } else {
      message = 'Error\nPlease check your settings';
    }

    return Scaffold(
      appBar: (sizingInformation.isDesktop
          ? null
          : AppBar(
              title: const Text('Rclone'),
            )),
      body: (rcloneDirectory == '' || webdavAccount == '')
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
            )
          : Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Column(
                  children: [
                    ListTile(
                      title: Text(t.home.options,
                          style: Theme.of(context).textTheme.titleMedium),
                      trailing: const HelpButton(),
                    ),
                    const RcloneMultiButtonCard(),
                    ListTile(
                      title: Text(t.home.manage,
                          style: Theme.of(context).textTheme.titleMedium),
                      trailing: const AddNewRcloneDisk(),
                    ),
                    Expanded(
                      child: (vdList.isEmpty)
                          ? const NoVdisks()
                          : Padding(
                              padding: const EdgeInsets.only(top: 5, bottom: 5),
                              child: ListView.builder(
                                itemCount: vdList.length,
                                itemBuilder: (context, index) {
                                  return RcloneVirtualDisk(vd: vdList[index]);
                                },
                              ),
                            ),
                    )
                  ],
                ),
              ),
            ),
    );
  }
}

class NoVdisks extends StatelessWidget {
  const NoVdisks({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Center(
      child: Text(t.rcloneOperation.noVdisks,
          style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class HelpButton extends StatelessWidget {
  const HelpButton({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return TextButton.icon(
      onPressed: () =>
          launchUrl(Uri.parse('https://github.com/Xmarmalade/alisthelper/wiki')),
      icon: const Icon(Icons.menu_book_rounded),
      label: Text(t.button.docs),
    );
  }
}

class RcloneVirtualDisk extends ConsumerWidget {
  const RcloneVirtualDisk({
    super.key,
    required this.vd,
  });

  final VirtualDiskState vd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final isRcloneRunning = ref.watch(
      rcloneProvider.select((s) => s.isRunning),
    );

    return Card(
      margin: const EdgeInsets.fromLTRB(20, 5, 20, 5),
      child: ListTile(
        titleAlignment: ListTileTitleAlignment.center,
        leading: Icon(
          vd.isMounted ? Icons.cloud_done_rounded : Icons.cloud_outlined,
          color: vd.isMounted
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        title: Text(vd.name.toUpperCase(),
            style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(
          RcloneOptionUtils.buildSummary(vd),
        ),
        trailing: Wrap(
          children: [
            EditRcloneDisk(disk: vd),
            IconButton(
              tooltip: t.settings.alistSettings.argumentsList.remove,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(t.rcloneOperation.deleteVdisk(name: vd.name)),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: Text(t.button.cancel),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.error,
                          foregroundColor:
                              Theme.of(context).colorScheme.onError,
                        ),
                        onPressed: () {
                          ref.read(rcloneProvider.notifier).deleteSpecific(vd);
                          Navigator.of(context).pop();
                        },
                        child: Text(t.button.yes),
                      ),
                    ],
                  ),
                );
              },
            ),
            IconButton(
              tooltip: vd.isMounted
                  ? t.rcloneOperation.endRclone
                  : t.rcloneOperation.startRclone,
              icon: vd.isMounted
                  ? const Icon(Icons.stop_rounded)
                  : const Icon(Icons.play_arrow_rounded),
              color: vd.isMounted && isRcloneRunning
                  ? Theme.of(context).colorScheme.error
                  : null,
              onPressed: !isRcloneRunning
                  ? null
                  : () {
                      ref.read(rcloneProvider.notifier).toggleMount(vd);
                    },
            ),
          ],
        ),
      ),
    );
  }
}
