import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/utils/native/tray_helper.dart';

class LanguagePage extends ConsumerWidget {
  const LanguagePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final activeLocale = ref.watch(settingsProvider.select((s) => s.locale));

    return Scaffold(
      appBar: AppBar(
        title: Text(t.languageSettings.language),
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800),
          child: RadioGroup<AppLocale?>(
            groupValue: activeLocale,
            onChanged: (locale) async {
              if (locale == null) {
                await LocaleSettings.useDeviceLocale();
              } else {
                await LocaleSettings.setLocale(locale);
              }
              await ref.read(settingsProvider.notifier).setLocale(locale);
              await refreshTray();
            },
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              children: [
                for (final locale in [null, ...AppLocale.values])
                  RadioListTile<AppLocale?>(
                    value: locale,
                    title: Text(
                      locale?.humanName ?? t.languageSettings.system,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

extension AppLocaleExt on AppLocale {
  String get humanName {
    return switch (this) {
      AppLocale.en => 'English',
      AppLocale.zhHansCn => '简体中文',
      AppLocale.zhHantTw => '正體中文',
    };
  }
}
