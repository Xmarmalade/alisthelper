import 'dart:async';

import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/rclone_provider.dart';
import 'package:alisthelper/widgets/pages/logs_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class AlistMultiButtonCard extends ConsumerWidget {
  const AlistMultiButtonCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final isRunning = ref.watch(alistProvider.select((s) => s.isRunning));
    final colorScheme = Theme.of(context).colorScheme;

    Future<void> openGUI() async {
      final Uri url = Uri.parse(ref.read(alistProvider).url);
      if (!await launchUrl(url)) {
        throw Exception('Could not launch the $url');
      }
    }

    return _OptionButtonGrid(
      children: [
        _OptionCardButton(
          icon: Icon(
            isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded,
            size: 26,
          ),
          label: isRunning
              ? t.alistOperation.endAlist
              : t.alistOperation.startAlist,
          foregroundColor: isRunning ? colorScheme.error : null,
          onPressed: isRunning
              ? () => ref.read(alistProvider.notifier).endAlist()
              : () => ref.read(alistProvider.notifier).startAlist(),
        ),
        _OptionCardButton(
          icon: const Icon(Icons.open_in_browser_rounded, size: 26),
          label: t.alistOperation.openGUI,
          onPressed: isRunning ? openGUI : null,
        ),
        _OptionCardButton(
          icon: const Icon(Icons.key_rounded, size: 26),
          label: t.alistOperation.genRandomPwd,
          onPressed: () => ref.read(alistProvider.notifier).genRandomPwd(),
        ),
        _OptionCardButton(
          icon: const Icon(Icons.info_rounded, size: 26),
          label: t.alistOperation.getVersion,
          onPressed: () => ref
              .read(alistProvider.notifier)
              .getAlistCurrentVersion(addToOutput: true),
        ),
      ],
    );
  }
}

class RcloneMultiButtonCard extends ConsumerWidget {
  const RcloneMultiButtonCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final (isRunning, unreadCount) = ref.watch(
      rcloneProvider.select((s) => (s.isRunning, s.output.length)),
    );
    final colorScheme = Theme.of(context).colorScheme;

    return _OptionButtonGrid(
      children: [
        _OptionCardButton(
          icon: Icon(
            isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded,
            size: 26,
          ),
          label: isRunning
              ? t.rcloneOperation.endRclone
              : t.rcloneOperation.startRclone,
          foregroundColor: isRunning ? colorScheme.error : null,
          onPressed: isRunning
              ? () => ref.read(rcloneProvider.notifier).endRclone()
              : () => ref.read(rcloneProvider.notifier).startRclone(),
        ),
        _OptionCardButton(
          icon: const Icon(Icons.info_rounded, size: 26),
          label: t.rcloneOperation.getRcloneInfo,
          onPressed: () => ref.read(rcloneProvider.notifier).getRcloneInfo(),
        ),
        _OptionCardButton(
          icon: Badge(
            isLabelVisible: unreadCount > 0,
            label: Text(unreadCount.toString()),
            child: const Icon(Icons.article_rounded, size: 26),
          ),
          label: t.rcloneOperation.viewLogs,
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => const Dialog.fullscreen(
                child: RcloneLogsPage(),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _OptionButtonGrid extends StatelessWidget {
  const _OptionButtonGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (children.length > 3 && constraints.maxWidth < 460) {
            final rows = <Widget>[];
            for (var i = 0; i < children.length; i += 2) {
              rows.add(
                Row(
                  spacing: 12,
                  children: [
                    Expanded(child: children[i]),
                    if (i + 1 < children.length)
                      Expanded(child: children[i + 1])
                    else
                      const Expanded(child: SizedBox.shrink()),
                  ],
                ),
              );
            }
            return Column(
              spacing: 12,
              children: rows,
            );
          }

          return Row(
            spacing: 12,
            children: [
              for (final child in children) Expanded(child: child),
            ],
          );
        },
      ),
    );
  }
}

class _OptionCardButton extends StatelessWidget {
  const _OptionCardButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.foregroundColor,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        foregroundColor: foregroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        minimumSize: const Size(0, 76),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 1.5,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon,
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
