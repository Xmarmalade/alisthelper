import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/model/updater_state.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/provider/updater_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ChooseRclonePackage extends ConsumerStatefulWidget {
  final bool isUpgrade;
  const ChooseRclonePackage({super.key, required this.isUpgrade});

  @override
  ConsumerState<ChooseRclonePackage> createState() =>
      _ChooseRclonePackageState();
}

class _ChooseRclonePackageState extends ConsumerState<ChooseRclonePackage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final current = ref.read(rcloneLatestReleaseProvider);
      if (!current.isLoading && (current.value == null || current.hasError)) {
        ref.read(rcloneLatestReleaseProvider.notifier).fetch();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colorScheme = Theme.of(context).colorScheme;
    ref.listen(rcloneLatestReleaseProvider, (_, next) {
      if (next.hasError && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(next.error.toString())));
      }
    });

    final upgradeStatus = ref.watch(
      updaterProvider.select((s) => s.upgradeStatus),
    );
    final rcloneDirectory = ref.watch(
      settingsProvider.select((s) => s.rcloneDirectory),
    );
    final releaseAsync = ref.watch(rcloneLatestReleaseProvider);

    return AlertDialog(
      title: Text(t.upgrade.selectPackage),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: ListTile(
              title: widget.isUpgrade
                  ? Text('Will be upgrade from: $rcloneDirectory')
                  : Text('Will be installed to: $rcloneDirectory'),
            ),
          ),
          Center(
            child: upgradeStatus == UpgradeStatus.installing
                ? const LinearProgressIndicator()
                : upgradeStatus == UpgradeStatus.complete
                    ? Container(
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        height: 30,
                        margin: const EdgeInsets.all(10),
                        child: Center(
                          child: Text(
                            'Installation complete',
                            style: TextStyle(
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      )
                    : Container(),
          ),
          SizedBox(
            width: double.maxFinite,
            height: 200,
            child: releaseAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text(t.upgrade.networkError)),
              data: (release) {
                final assets = release?.assets ?? const [];
                if (assets.isEmpty) {
                  return Center(child: Text(t.upgrade.networkError));
                }
                return ListView(
                  children: assets.map((asset) {
                    return ListTile(
                      title: Text(asset['name'] as String),
                      leading: const Icon(Icons.grid_view_outlined),
                      subtitle: Text(
                          '${((asset['size'] as num) / 1000000).toStringAsFixed(2)} MB'),
                      trailing: IconButton(
                        onPressed: () async {
                          try {
                            final notifier = ref.read(updaterProvider.notifier);
                            final url = asset['browser_download_url'] as String;
                            if (widget.isUpgrade) {
                              await notifier.upgradeRclone(url);
                            } else {
                              await notifier.installRclone(url);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())));
                            }
                          }
                        },
                        icon: const Icon(Icons.file_download_outlined),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.button.cancel),
        ),
      ],
    );
  }
}
