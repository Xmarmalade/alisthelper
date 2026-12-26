import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/model/alist_state.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ChooseAlistPackage extends ConsumerStatefulWidget {
  final bool isUpgrade;
  const ChooseAlistPackage({super.key, required this.isUpgrade});

  @override
  ConsumerState<ChooseAlistPackage> createState() => _ChooseAlistPackageState();
}

class _ChooseAlistPackageState extends ConsumerState<ChooseAlistPackage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final current = ref.read(alistLatestReleaseProvider);
      if (!current.isLoading && (current.value == null || current.hasError)) {
        ref.read(alistLatestReleaseProvider.notifier).fetch();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colorScheme = Theme.of(context).colorScheme;
    ref.listen(alistLatestReleaseProvider, (_, next) {
      if (next.hasError && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(next.error.toString())));
      }
    });

    final (alistArchitecture, upgradeStatus) = ref.watch(
      alistProvider.select((s) => (s.alistArchitecture, s.upgradeStatus)),
    );
    final workingDirectory = ref.watch(
      settingsProvider.select((s) => s.workingDirectory),
    );
    final releaseAsync = ref.watch(alistLatestReleaseProvider);

    return AlertDialog(
      title: Text(t.upgrade.selectPackage),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: ListTile(
              title: widget.isUpgrade
                  ? Text(
                      'Will be upgrade from: $workingDirectory, Your current Alist architecture: $alistArchitecture')
                  : Text('Will be installed to: $workingDirectory'),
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
            height: 300,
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
                            final notifier = ref.read(alistProvider.notifier);
                            final url = asset['browser_download_url'] as String;
                            if (widget.isUpgrade) {
                              await notifier.upgradeAlist(url);
                            } else {
                              await notifier.installAlist(url);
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
