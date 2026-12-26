import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/provider/settings_provider.dart';
import 'package:alisthelper/utils/textutils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class RcloneMountAccountTile extends ConsumerWidget {
  const RcloneMountAccountTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final webdavAccount = ref.watch(
      settingsProvider.select((s) => s.webdavAccount),
    );
    final (String user, String pwd) = webdavAccount.isEmpty
        ? ('dav', 'dav')
        : switch (TextUtils.accountParser(webdavAccount)) {
            [final u, final p, ...] => (u, p),
            _ => ('dav', 'dav'),
          };

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(20, 5, 20, 5),
      title: Text(
        t.settings.rcloneSettings.account.title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      trailing: FilledButton.tonal(
        onPressed: () async {
          final result = await showDialog<List<String>>(
            context: context,
            builder: (context) => _RcloneAccountDialog(
              initialUser: user,
              initialPassword: pwd,
            ),
          );
          if (result != null && result.length == 2) {
            final [newUser, newPwd] = result;
            await ref
                .read(settingsProvider.notifier)
                .setWebdavAccount(TextUtils.accountEncoder([newUser, newPwd]));
          }
        },
        child: Text(t.button.edit),
      ),
    );
  }
}

class _RcloneAccountDialog extends StatefulWidget {
  const _RcloneAccountDialog({
    required this.initialUser,
    required this.initialPassword,
  });

  final String initialUser;
  final String initialPassword;

  @override
  State<_RcloneAccountDialog> createState() => _RcloneAccountDialogState();
}

class _RcloneAccountDialogState extends State<_RcloneAccountDialog> {
  late final TextEditingController _userController;
  late final TextEditingController _pwdController;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _userController = TextEditingController(text: widget.initialUser);
    _pwdController = TextEditingController(text: widget.initialPassword);
  }

  @override
  void dispose() {
    _userController.dispose();
    _pwdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AlertDialog(
      title: Text(t.settings.rcloneSettings.account.description),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.button.cancel),
        ),
        FilledButton.tonal(
          onPressed: () {
            Navigator.of(context)
                .pop([_userController.text, _pwdController.text]);
          },
          child: Text(t.button.save),
        ),
      ],
      content: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            TextField(
              controller: _userController,
              decoration: InputDecoration(
                labelText: t.settings.rcloneSettings.account.name,
              ),
            ),
            TextField(
              controller: _pwdController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: t.settings.rcloneSettings.account.pass,
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show' : 'Hide',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
