import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProxyTile extends ConsumerWidget {
  const ProxyTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final currentProxy = ref.watch(settingsProvider.select((s) => s.proxy));

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(20, 5, 20, 5),
      title: Text(
        t.settings.alistSettings.proxy.title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text((currentProxy != null && currentProxy.isNotEmpty)
          ? currentProxy
          : t.settings.alistSettings.proxy.hint),
      trailing: FilledButton.tonal(
        onPressed: () async {
          final proxyController = TextEditingController(text: currentProxy);
          final String? proxy = await showDialog<String>(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: Text(t.settings.alistSettings.proxy.title),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    TextField(
                      controller: proxyController,
                      decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          labelText: t.settings.alistSettings.proxy.title,
                          hintText: 'http://yourproxy:port',
                          helperText: t.settings.alistSettings.proxy.hint),
                    ),
                  ],
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(t.button.cancel),
                  ),
                  FilledButton.tonal(
                    onPressed: () {
                      Navigator.of(context).pop(proxyController.text);
                    },
                    child: Text(t.button.ok),
                  ),
                ],
              );
            },
          );
          proxyController.dispose();
          if (proxy != null && proxy != currentProxy) {
            try {
              if (Uri.parse(proxy).isAbsolute || proxy.isEmpty) {
                await ref.read(alistProvider.notifier).setProxy(proxy);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(t.settings.alistSettings.proxy.success),
                    ),
                  );
                }
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(t.settings.alistSettings.proxy.error),
                    ),
                  );
                }
              }
            } on Exception catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        t.settings.alistSettings.proxy.error + e.toString()),
                  ),
                );
              }
            }
          }
        },
        child: Text(t.button.edit),
      ),
    );
  }
}
