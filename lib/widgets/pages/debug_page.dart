import 'dart:io';

import 'package:alisthelper/provider/app_arguments_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class DebugPage extends ConsumerWidget {
  const DebugPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appArguments = ref.watch(appArgumentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug'),
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Column(
                  children: [
                    DebugEntry(name: 'Debug Mode', value: kDebugMode.toString()),
                    DebugEntry(
                        name: 'App Arguments',
                        value:
                            appArguments.isEmpty ? null : appArguments.join(' ')),
                    DebugEntry(
                        name: 'Dart SDK Version', value: Platform.version),
                    DebugEntry(
                        name: 'Platform', value: Platform.operatingSystem),
                    DebugEntry(
                        name: 'Platform Version',
                        value: Platform.operatingSystemVersion),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DebugEntry extends StatelessWidget {
  final String name;
  final String? value;

  const DebugEntry({super.key, required this.name, required this.value});

  void _copy(BuildContext context) {
    if (value == null) return;
    Clipboard.setData(ClipboardData(text: value.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $name to clipboard!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(name),
      subtitle: Text(value ?? '-'),
      onTap: value == null ? null : () => _copy(context),
      trailing: value == null
          ? null
          : IconButton(
              tooltip: MaterialLocalizations.of(context).copyButtonLabel,
              icon: const Icon(Icons.copy),
              onPressed: () => _copy(context),
            ),
    );
  }
}
