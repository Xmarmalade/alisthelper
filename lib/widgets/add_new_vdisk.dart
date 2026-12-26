import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/model/virtual_disk_state.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/rclone_provider.dart';
import 'package:alisthelper/utils/textutils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class AddNewRcloneDisk extends ConsumerWidget {
  const AddNewRcloneDisk({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final bool isAlistRunning = ref.watch(
      alistProvider.select((s) => s.isRunning),
    );
    final bool isRcloneRunning = ref.watch(
      rcloneProvider.select((s) => s.isRunning),
    );

    return FilledButton.icon(
      onPressed: !(isAlistRunning && isRcloneRunning)
          ? null
          : () => showDialog<void>(
                context: context,
                builder: (BuildContext context) {
                  return const _RcloneDiskDialog(isEdit: false);
                },
              ),
      label: Text(t.button.add),
      icon: const Icon(Icons.playlist_add),
    );
  }
}

class EditRcloneDisk extends StatelessWidget {
  const EditRcloneDisk({super.key, required this.disk});

  final VirtualDiskState disk;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.t.button.edit,
      icon: const Icon(Icons.settings),
      onPressed: () {
        showDialog<void>(
          context: context,
          builder: (BuildContext context) {
            return _RcloneDiskDialog(isEdit: true, initialDisk: disk);
          },
        );
      },
    );
  }
}

class _RcloneDiskDialog extends ConsumerStatefulWidget {
  const _RcloneDiskDialog({
    required this.isEdit,
    this.initialDisk,
  });

  final bool isEdit;
  final VirtualDiskState? initialDisk;

  @override
  ConsumerState<_RcloneDiskDialog> createState() => _RcloneDiskDialogState();
}

class _RcloneDiskDialogState extends ConsumerState<_RcloneDiskDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _pathController;
  late final TextEditingController _mountPointController;
  late final TextEditingController _extraFlagsController;
  late bool _autoMount;

  @override
  void initState() {
    super.initState();
    final disk = widget.initialDisk;
    _nameController = TextEditingController(text: disk?.name ?? '');
    _pathController = TextEditingController(text: disk?.path ?? '');
    _mountPointController = TextEditingController(text: disk?.mountPoint ?? '');
    _extraFlagsController =
        TextEditingController(text: disk?.extraFlags.join(' ') ?? '');
    _autoMount = disk?.autoMount ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pathController.dispose();
    _mountPointController.dispose();
    _extraFlagsController.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      final nextDisk = VirtualDiskState(
        isMounted: false,
        name: _nameController.text,
        path: _pathController.text,
        mountPoint: _mountPointController.text,
        extraFlags: TextUtils.flagsParser(_extraFlagsController.text),
        autoMount: _autoMount,
      );
      final notifier = ref.read(rcloneProvider.notifier);
      if (widget.isEdit) {
        notifier.modify(nextDisk);
      } else {
        notifier.add(nextDisk);
      }
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final vd = widget.initialDisk ?? const VirtualDiskState(vendor: 'new');
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: Text(t.rcloneOperation.createVdisk.title),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _save,
                child: Text(t.button.save),
              ),
            ),
          ],
        ),
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 800),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Column(
              textBaseline: TextBaseline.alphabetic,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(t.rcloneOperation.createVdisk.description),
                Expanded(
                  child: AddRcloneDiskForm(
                    formKey: _formKey,
                    nameController: _nameController,
                    pathController: _pathController,
                    mountPointController: _mountPointController,
                    extraFlagsController: _extraFlagsController,
                    vd: vd,
                    autoMount: _autoMount,
                    onAutoMountChanged: (value) {
                      setState(() {
                        _autoMount = value;
                      });
                    },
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

class AddRcloneDiskForm extends ConsumerWidget {
  const AddRcloneDiskForm({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.pathController,
    required this.mountPointController,
    required this.extraFlagsController,
    required this.vd,
    required this.autoMount,
    required this.onAutoMountChanged,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController pathController;
  final TextEditingController mountPointController;
  final TextEditingController extraFlagsController;
  final VirtualDiskState vd;
  final bool autoMount;
  final ValueChanged<bool> onAutoMountChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final drives = ref.watch(rcloneProvider.select((s) => s.alistRoot));

    final List<DropdownMenuEntry<String>> driveEntries = [
      for (final drive in drives)
        DropdownMenuEntry<String>(value: drive, label: drive),
    ];

    return Form(
      key: formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 20, 0, 20),
        children: [
          TextFormField(
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: t.rcloneOperation.createVdisk.name,
              helperText: t.rcloneOperation.createVdisk.nameHint,
              prefixIcon: const Icon(Icons.file_copy_rounded),
              hintText: 'OneDrive',
            ),
            controller: nameController,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter a name';
              }
              return null;
            },
            enabled: (vd.vendor == 'new'),
          ),
          const Padding(padding: EdgeInsets.only(top: 20)),
          DropdownMenu<String>(
            expandedInsets: EdgeInsets.zero,
            initialSelection: vd.path,
            controller: pathController,
            leadingIcon: const Icon(Icons.folder),
            label: Text(t.rcloneOperation.createVdisk.path),
            hintText: 'onedrive',
            helperText: t.rcloneOperation.createVdisk.pathHint,
            dropdownMenuEntries: driveEntries,
            enabled: (vd.vendor == 'new'),
          ),
          const Padding(padding: EdgeInsets.only(top: 20)),
          TextFormField(
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: t.rcloneOperation.createVdisk.mountPoint,
              prefixIcon: const Icon(Icons.sd_storage_rounded),
              helperText: t.rcloneOperation.createVdisk.mountPointHint,
              hintText: 'T',
            ),
            controller: mountPointController,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter a mount point';
              } else if (!value.contains(RegExp(r'[A-Za-z]'))) {
                return 'Please enter a letter';
              }
              return null;
            },
          ),
          const Padding(padding: EdgeInsets.only(top: 20)),
          TextFormField(
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: t.rcloneOperation.createVdisk.extraFlags,
              prefixIcon: const Icon(Icons.code),
              hintText: '--vfs-cache-mode writes --vfs-cache-max-size 100M',
              helperText: t.rcloneOperation.createVdisk.extraFlagsHint,
            ),
            controller: extraFlagsController,
          ),
          ListTile(
            contentPadding: const EdgeInsets.all(8),
            title: Text(t.rcloneOperation.createVdisk.enableAutoMount),
            subtitle: Text(t.rcloneOperation.createVdisk.enableAutoMountHint),
            leading: const Icon(Icons.drive_file_move),
            trailing: Switch(
              value: autoMount,
              onChanged: onAutoMountChanged,
            ),
          ),
        ],
      ),
    );
  }
}
