import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ChangeThemeModeTile extends ConsumerWidget {
  const ChangeThemeModeTile({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final themeMode = ref.watch(
      settingsProvider.select((s) => s.themeMode),
    );
    return ListTile(
      leading: Icon(
        Icons.dark_mode,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(t.settings.interfaceSettings.themeMode),
      trailing: FilledButton.tonal(
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(t.settings.interfaceSettings.themeMode),
              content: RadioGroup<ThemeMode>(
                groupValue: themeMode,
                onChanged: (value) {
                  if (value == null) return;
                  ref.read(settingsProvider.notifier).setThemeMode(value);
                  Navigator.pop(context);
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile(
                      title: Text(t.settings.theme.system),
                      value: ThemeMode.system,
                    ),
                    RadioListTile(
                      title: Text(t.settings.theme.light),
                      value: ThemeMode.light,
                    ),
                    RadioListTile(
                      title: Text(t.settings.theme.dark),
                      value: ThemeMode.dark,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(t.button.cancel),
                ),
              ],
            ),
          );
        },
        child: Text(themeMode == ThemeMode.system
            ? t.settings.theme.system
            : themeMode == ThemeMode.light
                ? t.settings.theme.light
                : t.settings.theme.dark),
      ),
    );
  }
}

class ChangeThemeColorTile extends ConsumerWidget {
  const ChangeThemeColorTile({super.key});

  static const themeColors = <String, Color>{
    'Crimson': Color.fromARGB(255, 220, 20, 60),
    'Orange': Colors.orange,
    'Chrome': Color.fromARGB(255, 230, 184, 0),
    'Grass': Colors.lightGreen,
    'Teal': Colors.teal,
    'Cyan': Colors.cyan,
    'Sea Foam': Color.fromARGB(255, 112, 193, 207),
    'Ice': Color.fromARGB(255, 115, 155, 208),
    'Blue': Colors.blue,
    'Indigo': Colors.indigo,
    'Violet': Colors.deepPurple,
    'Orchid': Color.fromARGB(255, 218, 112, 214),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final themeColor = ref.watch(
      settingsProvider.select((s) => s.themeColor),
    );
    return ListTile(
      leading: Icon(
        Icons.color_lens_rounded,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(t.settings.interfaceSettings.themeColor),
      trailing: FilledButton.tonal(
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(t.settings.interfaceSettings.themeColor),
              content: RadioGroup<Color>(
                groupValue: themeColor,
                onChanged: (value) {
                  if (value == null) return;
                  ref.read(settingsProvider.notifier).setThemeColor(value);
                  Navigator.pop(context);
                },
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: themeColors.entries
                        .map((entry) => RadioListTile(
                              activeColor: entry.value,
                              title: Text(entry.key),
                              value: entry.value,
                            ))
                        .toList(),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(t.button.cancel),
                ),
              ],
            ),
          );
        },
        child: Text(t.button.select),
      ),
    );
  }
}
