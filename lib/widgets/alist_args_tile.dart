import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/rclone_provider.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class AlistArgsTile extends ConsumerWidget {
  const AlistArgsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final alistArgs = ref.watch(settingsProvider.select((s) => s.alistArgs));

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(20, 5, 20, 5),
      title: Text(
        t.settings.alistSettings.argumentsList.title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(alistArgs.join(', ')),
      trailing: FilledButton.tonal(
        onPressed: () async {
          final args = await showDialog<List<String>>(
            context: context,
            builder: (context) => _AlistArgsDialog(
              initialArgs: alistArgs,
            ),
          );
          if (args != null) {
            if (args.isEmpty) {
              args.add('');
            }
            await ref.read(alistProvider.notifier).setAlistArgs(args);
          }
        },
        child: Text(t.button.edit),
      ),
    );
  }
}

class _AlistArgsDialog extends StatefulWidget {
  const _AlistArgsDialog({required this.initialArgs});

  final List<String> initialArgs;

  @override
  __AlistArgsDialogState createState() => __AlistArgsDialogState();
}

class __AlistArgsDialogState extends State<_AlistArgsDialog> {
  late List<String> args;

  @override
  void initState() {
    super.initState();
    args = List.from(widget.initialArgs);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AlertDialog(
      title: Text(t.settings.alistSettings.argumentsList.title),
      content: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(
              t.settings.alistSettings.argumentsList.description,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            for (var i = 0; i < args.length; i++)
              Row(
                key: UniqueKey(),
                spacing: 4,
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: args[i],
                      onChanged: (value) => args[i] = value,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        args.removeAt(i);
                        if (args.isEmpty) {
                          args.add('');
                        }
                      });
                    },
                    tooltip: t.settings.alistSettings.argumentsList.remove,
                    icon: const Icon(Icons.delete_forever_rounded),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        args.insert(i + 1, '');
                      });
                    },
                    tooltip: t.settings.alistSettings.argumentsList.addArgument,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.button.cancel),
        ),
        FilledButton.tonal(
          onPressed: () => Navigator.of(context).pop(args),
          child: Text(t.button.save),
        ),
      ],
    );
  }
}

class RcloneArgsTile extends ConsumerWidget {
  const RcloneArgsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final rcloneArgs = ref.watch(settingsProvider.select((s) => s.rcloneArgs));
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(20, 5, 20, 5),
      title: Text(
        t.settings.alistSettings.argumentsList.title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(rcloneArgs.join(', ')),
      trailing: FilledButton.tonal(
        onPressed: () async {
          final args = await showDialog<List<String>>(
            context: context,
            builder: (context) => _RcloneArgsDialog(
              initialArgs: rcloneArgs,
            ),
          );
          if (args != null) {
            if (args.isEmpty) {
              args.add('');
            }
            await ref.read(rcloneProvider.notifier).endRclone();
            await ref.read(settingsProvider.notifier).setRcloneArgs(args);
          }
        },
        child: Text(t.button.edit),
      ),
    );
  }
}

class _RcloneArgsDialog extends StatefulWidget {
  const _RcloneArgsDialog({required this.initialArgs});

  final List<String> initialArgs;

  @override
  __RcloneArgsDialogState createState() => __RcloneArgsDialogState();
}

class __RcloneArgsDialogState extends State<_RcloneArgsDialog> {
  late List<String> args;

  @override
  void initState() {
    super.initState();
    args = List.from(widget.initialArgs);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AlertDialog(
      title: Text(t.settings.alistSettings.argumentsList.title),
      content: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(
              t.settings.alistSettings.argumentsList.descriptionForRclone,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            for (var i = 0; i < args.length; i++)
              Row(
                key: UniqueKey(),
                spacing: 4,
                children: [
                  Expanded(
                    child: TextFormField(
                      minLines: 1,
                      maxLines: 4,
                      initialValue: args[i],
                      onChanged: (value) => args[i] = value,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        args.removeAt(i);
                        if (args.isEmpty) {
                          args.add('');
                        }
                      });
                    },
                    tooltip: t.settings.alistSettings.argumentsList.remove,
                    icon: const Icon(Icons.delete_forever_rounded),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        args.insert(i + 1, '');
                      });
                    },
                    tooltip: t.settings.alistSettings.argumentsList.addArgument,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.button.cancel),
        ),
        TextButton(
          onPressed: () {
            setState(() {
              args = [''];
            });
          },
          child: Text(t.settings.alistSettings.argumentsList.removeAll),
        ),
        FilledButton.tonal(
          onPressed: () {
            if (args.length == 1 && args[0].contains(' ')) {
              args = args[0].split(' ');
              if (args[0].contains('rclone')) {
                args.removeAt(0);
              }
              for (var i = 0; i < args.length; i++) {
                if (args[i].contains('"')) {
                  args[i] = args[i].replaceAll('"', '');
                }
              }
            }
            Navigator.of(context).pop(args);
          },
          child: Text(t.button.save),
        ),
      ],
    );
  }
}
