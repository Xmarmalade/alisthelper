import 'dart:io';

import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class WorkingDirectoryTile extends ConsumerWidget {
  const WorkingDirectoryTile({super.key});

  Future<void> openDirectory(String dir) async {
    final Uri url = Uri.parse('file:$dir');
    if (!await launchUrl(url)) {
      throw Exception('Could not launch the $url');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final workingDirectory = ref.watch(
      settingsProvider.select((s) => s.workingDirectory),
    );

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(20, 5, 20, 5),
      title: Text(
        t.settings.alistSettings.workingDirectory.title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(workingDirectory),
      trailing: FilledButton.tonal(
        onPressed: () async {
          final workingDirectoryController =
              TextEditingController(text: workingDirectory);
          final String? path = await showDialog<String>(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: Text(t.settings.alistSettings.workingDirectory.title),
                content: TextField(
                  controller: workingDirectoryController,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText:
                        t.settings.alistSettings.workingDirectory.description,
                    helperText: t.settings.alistSettings.workingDirectory.hint,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.folder_open_rounded),
                      onPressed: () async {
                        final String? selectedDirectory =
                            await getDirectoryPath();
                        if (selectedDirectory != null) {
                          workingDirectoryController.text = selectedDirectory;
                        }
                      },
                      tooltip:
                          t.settings.alistSettings.workingDirectory.chooseFrom,
                    ),
                  ),
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(t.button.cancel),
                  ),
                  FilledButton.tonal(
                    onPressed: () async {
                      final directory =
                          Directory(workingDirectoryController.text);
                      final String programName =
                          Platform.isWindows ? 'alist.exe' : 'alist';
                      try {
                        final List<FileSystemEntity> files =
                            await directory.list().toList();
                        if (files.any(
                            (element) => element.path.endsWith(programName))) {
                          if (context.mounted) {
                            Navigator.of(context)
                                .pop(workingDirectoryController.text);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(t
                                    .settings.alistSettings.workingDirectory
                                    .found(exec: programName)),
                              ),
                            );
                          }
                        } else {
                          workingDirectoryController.text = workingDirectory;
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(t
                                    .settings.alistSettings.workingDirectory
                                    .notFound(exec: programName)),
                              ),
                            );
                          }
                        }
                      } on Exception catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(e.toString()),
                            ),
                          );
                        }
                      }
                    },
                    child: Text(t.button.ok),
                  ),
                ],
              );
            },
          );
          workingDirectoryController.dispose();
          if (path != null) {
            await ref.read(alistProvider.notifier).setWorkDir(path);
          }
        },
        child: Text(t.button.select),
      ),
      onLongPress: () {
        openDirectory(workingDirectory);
      },
    );
  }
}

class RcloneDirectoryTile extends ConsumerWidget {
  const RcloneDirectoryTile({super.key});

  Future<void> openDirectory(String dir) async {
    final Uri url = Uri.parse('file:$dir');
    if (!await launchUrl(url)) {
      throw Exception('Could not launch the $url');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final rcloneDirectory = ref.watch(
      settingsProvider.select((s) => s.rcloneDirectory),
    );

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(20, 5, 20, 5),
      title: Text(
        t.settings.alistSettings.workingDirectory.title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(rcloneDirectory),
      trailing: FilledButton.tonal(
        onPressed: () async {
          final rcloneDirectoryController =
              TextEditingController(text: rcloneDirectory);
          final String? path = await showDialog<String>(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: Text(t.settings.alistSettings.workingDirectory.title),
                content: Wrap(
                  children: [
                    TextField(
                      controller: rcloneDirectoryController,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: t.settings.alistSettings.workingDirectory
                            .description,
                        hintText: 'home/user/rclone',
                        helperText:
                            t.settings.alistSettings.workingDirectory.hint,
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.folder_open_rounded),
                          onPressed: () async {
                            final String? selectedDirectory =
                                await getDirectoryPath();
                            if (selectedDirectory != null) {
                              rcloneDirectoryController.text =
                                  selectedDirectory;
                            }
                          },
                          tooltip: t.settings.alistSettings.workingDirectory
                              .chooseFrom,
                        ),
                      ),
                    ),
                  ],
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(t.button.cancel),
                  ),
                  FilledButton.tonal(
                    onPressed: () async {
                      final directory =
                          Directory(rcloneDirectoryController.text);
                      final String programName =
                          Platform.isWindows ? 'rclone.exe' : 'rclone';
                      try {
                        final List<FileSystemEntity> files =
                            await directory.list().toList();
                        if (files.any(
                            (element) => element.path.endsWith(programName))) {
                          if (context.mounted) {
                            Navigator.of(context)
                                .pop(rcloneDirectoryController.text);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(t
                                    .settings.alistSettings.workingDirectory
                                    .found(exec: programName)),
                              ),
                            );
                          }
                        } else {
                          rcloneDirectoryController.text = rcloneDirectory;
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(t
                                    .settings.alistSettings.workingDirectory
                                    .notFound(exec: programName)),
                              ),
                            );
                          }
                        }
                      } on Exception catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(e.toString()),
                            ),
                          );
                        }
                      }
                    },
                    child: Text(t.button.ok),
                  ),
                ],
              );
            },
          );
          rcloneDirectoryController.dispose();
          if (path != null) {
            await ref.read(settingsProvider.notifier).setRcloneDirectory(path);
          }
        },
        child: Text(t.button.select),
      ),
      onLongPress: () {
        openDirectory(rcloneDirectory);
      },
    );
  }
}
