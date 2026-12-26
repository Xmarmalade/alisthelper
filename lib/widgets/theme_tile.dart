import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

extension _ThemeModeExt on ThemeMode {
  String label(Translations t) {
    return switch (this) {
      ThemeMode.system => t.settings.theme.system,
      ThemeMode.light => t.settings.theme.light,
      ThemeMode.dark => t.settings.theme.dark,
    };
  }

  IconData get icon {
    return switch (this) {
      ThemeMode.system => Icons.brightness_auto_rounded,
      ThemeMode.light => Icons.light_mode_rounded,
      ThemeMode.dark => Icons.dark_mode_rounded,
    };
  }
}

class ChangeThemeModeTile extends ConsumerWidget {
  const ChangeThemeModeTile({
    super.key,
  });

  Future<void> _showThemeModeDialog(
    BuildContext context,
    WidgetRef ref,
    ThemeMode themeMode,
  ) {
    final t = context.t;
    return showDialog<void>(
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
              for (final mode in ThemeMode.values)
                RadioListTile<ThemeMode>(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  secondary: Icon(mode.icon),
                  title: Text(mode.label(t)),
                  value: mode,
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
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final themeMode = ref.watch(
      settingsProvider.select((s) => s.themeMode),
    );
    return ListTile(
      leading: Icon(
        themeMode.icon,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(t.settings.interfaceSettings.themeMode),
      onTap: () => _showThemeModeDialog(context, ref, themeMode),
      trailing: FilledButton.tonal(
        onPressed: () => _showThemeModeDialog(context, ref, themeMode),
        child: Text(themeMode.label(t)),
      ),
    );
  }
}

class ChangeThemeColorTile extends ConsumerWidget {
  const ChangeThemeColorTile({super.key});

  Future<void> _showThemeColorDialog(
    BuildContext context,
    WidgetRef ref,
    Color themeColor,
  ) async {
    final selectedColor = await showDialog<Color>(
      context: context,
      builder: (context) => _ThemeColorPickerDialog(
        initialColor: themeColor,
      ),
    );
    if (selectedColor != null &&
        selectedColor.toARGB32() != themeColor.toARGB32()) {
      await ref.read(settingsProvider.notifier).setThemeColor(selectedColor);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final themeColor = ref.watch(
      settingsProvider.select((s) => s.themeColor),
    );
    final currentOption = ThemeColorOption.fromColor(themeColor);
    final colorLabel =
        currentOption?.label(t) ?? ThemeColorOption.formatHex(themeColor);

    return ListTile(
      leading: Icon(
        Icons.color_lens_rounded,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(t.settings.interfaceSettings.themeColor),
      onTap: () => _showThemeColorDialog(context, ref, themeColor),
      trailing: FilledButton.tonal(
        onPressed: () => _showThemeColorDialog(context, ref, themeColor),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ColorSwatchCircle(
              color: themeColor,
              size: 14,
            ),
            const SizedBox(width: 8),
            Text(colorLabel),
          ],
        ),
      ),
    );
  }
}

class _ThemeColorPickerDialog extends StatefulWidget {
  const _ThemeColorPickerDialog({
    required this.initialColor,
  });

  final Color initialColor;

  @override
  State<_ThemeColorPickerDialog> createState() =>
      _ThemeColorPickerDialogState();
}

class _ThemeColorPickerDialogState extends State<_ThemeColorPickerDialog> {
  late Color _selectedColor;

  @override
  void initState() {
    super.initState();
    _selectedColor = widget.initialColor;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final brightness = Theme.of(context).brightness;
    final previewTheme = AlistHelperTheme(_selectedColor).buildTheme(brightness);
    final selectedOption = ThemeColorOption.fromColor(_selectedColor);
    final selectedLabel =
        selectedOption?.label(t) ?? ThemeColorOption.formatHex(_selectedColor);

    return AnimatedTheme(
      data: previewTheme,
      duration: const Duration(milliseconds: 200),
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;

          return AlertDialog(
            title: Text(t.settings.interfaceSettings.themeColor),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ThemePreviewCard(
                      color: _selectedColor,
                      label: selectedLabel,
                      previewBadge: t.settings.theme.preview,
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount =
                            constraints.maxWidth >= 340 ? 4 : 3;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: ThemeColorOption.values.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            mainAxisExtent: 76,
                          ),
                          itemBuilder: (context, index) {
                            final option = ThemeColorOption.values[index];
                            final isSelected = option.color.toARGB32() ==
                                _selectedColor.toARGB32();
                            return _ThemeColorItem(
                              option: option,
                              label: option.label(t),
                              isSelected: isSelected,
                              colorScheme: colorScheme,
                              onTap: () {
                                setState(() {
                                  _selectedColor = option.color;
                                });
                              },
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(t.button.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(_selectedColor),
                child: Text(t.button.ok),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({
    required this.color,
    required this.label,
    required this.previewBadge,
  });

  final Color color;
  final String label;
  final String previewBadge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.palette_rounded,
                  size: 20,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      ThemeColorOption.formatHex(color),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  previewBadge,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: ColoredBox(color: colorScheme.primary),
                  ),
                  Expanded(
                    child: ColoredBox(color: colorScheme.primaryContainer),
                  ),
                  Expanded(
                    child: ColoredBox(color: colorScheme.secondaryContainer),
                  ),
                  Expanded(
                    child: ColoredBox(color: colorScheme.tertiaryContainer),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeColorItem extends StatelessWidget {
  const _ThemeColorItem({
    required this.option,
    required this.label,
    required this.isSelected,
    required this.colorScheme,
    required this.onTap,
  });

  final ThemeColorOption option;
  final String label;
  final bool isSelected;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: isSelected
            ? colorScheme.primaryContainer.withValues(alpha: 0.65)
            : colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected
                ? colorScheme.primary
                : colorScheme.outlineVariant.withValues(alpha: 0.5),
            width: isSelected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ColorSwatchCircle(
                  color: option.color,
                  size: 32,
                  selected: isSelected,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: isSelected
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurface,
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

class _ColorSwatchCircle extends StatelessWidget {
  const _ColorSwatchCircle({
    required this.color,
    required this.size,
    this.selected = false,
  });

  final Color color;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final checkColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
            ? Colors.white
            : Colors.black87;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
        ),
      ),
      child: selected
          ? Icon(
              Icons.check_rounded,
              size: size * 0.6,
              color: checkColor,
            )
          : null,
    );
  }
}
