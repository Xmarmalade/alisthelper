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
          title: Text(t.languageSettings.language,
              style: const TextStyle(fontWeight: FontWeight.bold))),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
            children: [
              ...[null, ...AppLocale.values].map((locale) {
                return ListTile(
                  onTap: () async {
                    if (locale == null) {
                      await LocaleSettings.useDeviceLocale();
                    } else {
                      await LocaleSettings.setLocale(locale);
                    }
                    await ref
                        .read(settingsProvider.notifier)
                        .setLocale(locale);
                    await refreshTray();
                  },
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                            locale?.humanName ?? t.languageSettings.system),
                      ),
                      if (locale == activeLocale) ...[
                        const SizedBox(width: 10),
                        Icon(
                          Icons.check_circle,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    ],
                  ),
                );
              })
            ],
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
