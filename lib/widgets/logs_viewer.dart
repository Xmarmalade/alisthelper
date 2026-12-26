import 'package:alisthelper/theme.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class LogListTile extends StatelessWidget {
  final String logText;

  const LogListTile({super.key, required this.logText});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isWarning = logText.contains('WARN') ||
        logText.contains('ERR') ||
        logText.contains('FATA') ||
        logText.contains('Exception') ||
        logText.contains('CRITICAL');
    return ListTile(
      leading: Icon(
        isWarning ? Icons.warning : Icons.info,
        color: isWarning ? colorScheme.error : colorScheme.primary,
      ),
      title: Text(
        logText,
        style: AlistHelperTheme.monospaceTextStyle(fontSize: 13),
      ),
      trailing: IconButton(
        tooltip: MaterialLocalizations.of(context).copyButtonLabel,
        icon: const Icon(Icons.copy),
        onPressed: () => Clipboard.setData(ClipboardData(text: logText)),
      ),
    );
  }
}

class LogsViewer extends StatefulWidget {
  final List<String> output;

  const LogsViewer({super.key, required this.output});

  @override
  State<LogsViewer> createState() => _LogsViewerState();
}

class _LogsViewerState extends State<LogsViewer> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollDown() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollDown());
    return ListView.builder(
      shrinkWrap: true,
      controller: _scrollController,
      itemCount: widget.output.length,
      itemBuilder: (context, index) {
        return LogListTile(logText: widget.output[index]);
      },
    );
  }
}
