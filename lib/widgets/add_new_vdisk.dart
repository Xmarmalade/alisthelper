import 'dart:convert';
import 'dart:io';

import 'package:alisthelper/i18n/strings.g.dart';
import 'package:alisthelper/model/rclone_mount_options.dart';
import 'package:alisthelper/model/virtual_disk_state.dart';
import 'package:alisthelper/provider/alist_provider.dart';
import 'package:alisthelper/provider/rclone_provider.dart';
import 'package:alisthelper/theme.dart';
import 'package:alisthelper/utils/rclone_option_utils.dart';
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
      icon: const Icon(Icons.add_rounded),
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
      icon: const Icon(Icons.edit_rounded),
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

  // Basic
  late final TextEditingController _nameController;
  late final TextEditingController _pathController;
  late final TextEditingController _mountPointController;
  late final TextEditingController _volumeNameController;
  late bool _autoMount;

  // VFS
  late VfsCacheMode _cacheMode;
  late bool _readOnly;
  late final TextEditingController _dirCacheTimeController;
  late final TextEditingController _cacheMaxSizeController;
  late final TextEditingController _cacheMaxAgeController;
  late final TextEditingController _cacheMinFreeSpaceController;
  late final TextEditingController _writeBackController;
  late final TextEditingController _chunkSizeController;
  late final TextEditingController _chunkSizeLimitController;
  late final TextEditingController _chunkStreamsController;
  late final TextEditingController _readAheadController;
  late final TextEditingController _diskSpaceTotalSizeController;
  late bool _refresh;
  late bool _noModTime;
  late bool _noChecksum;
  late bool _fastFingerprint;

  // Mount / platform
  late bool _networkMode;
  late bool _allowOther;
  late bool _allowNonEmpty;
  late final TextEditingController _attrTimeoutController;
  late bool _noAppleDouble;
  late bool _noAppleXattr;
  late final TextEditingController _extraOptionsController;
  late final TextEditingController _extraFlagsController;

  @override
  void initState() {
    super.initState();
    final disk = widget.initialDisk;
    final vfs = disk?.vfsOptions ?? RcloneVfsOptions.standardPreset;
    final mount = disk?.mountOptions ?? const RcloneMountOptions();

    _nameController = TextEditingController(text: disk?.name ?? '');
    _pathController = TextEditingController(text: disk?.path ?? '');
    _mountPointController = TextEditingController(text: disk?.mountPoint ?? '');
    _volumeNameController = TextEditingController(text: mount.volumeName);
    _autoMount = disk?.autoMount ?? false;

    _cacheMode = vfs.cacheMode;
    _readOnly = vfs.readOnly;
    _dirCacheTimeController = TextEditingController(text: vfs.dirCacheTime);
    _cacheMaxSizeController = TextEditingController(text: vfs.cacheMaxSize);
    _cacheMaxAgeController = TextEditingController(text: vfs.cacheMaxAge);
    _cacheMinFreeSpaceController =
        TextEditingController(text: vfs.cacheMinFreeSpace);
    _writeBackController = TextEditingController(text: vfs.writeBack);
    _chunkSizeController = TextEditingController(text: vfs.chunkSize);
    _chunkSizeLimitController = TextEditingController(text: vfs.chunkSizeLimit);
    _chunkStreamsController =
        TextEditingController(text: vfs.chunkStreams.toString());
    _readAheadController = TextEditingController(text: vfs.readAhead);
    _diskSpaceTotalSizeController =
        TextEditingController(text: vfs.diskSpaceTotalSize);
    _refresh = vfs.refresh;
    _noModTime = vfs.noModTime;
    _noChecksum = vfs.noChecksum;
    _fastFingerprint = vfs.fastFingerprint;

    _networkMode = mount.networkMode;
    _allowOther = mount.allowOther;
    _allowNonEmpty = mount.allowNonEmpty;
    _attrTimeoutController = TextEditingController(text: mount.attrTimeout);
    _noAppleDouble = mount.noAppleDouble;
    _noAppleXattr = mount.noAppleXattr;
    _extraOptionsController =
        TextEditingController(text: mount.extraOptions.join(', '));
    _extraFlagsController =
        TextEditingController(text: mount.extraFlags.join(', '));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pathController.dispose();
    _mountPointController.dispose();
    _volumeNameController.dispose();
    _dirCacheTimeController.dispose();
    _cacheMaxSizeController.dispose();
    _cacheMaxAgeController.dispose();
    _cacheMinFreeSpaceController.dispose();
    _writeBackController.dispose();
    _chunkSizeController.dispose();
    _chunkSizeLimitController.dispose();
    _chunkStreamsController.dispose();
    _readAheadController.dispose();
    _diskSpaceTotalSizeController.dispose();
    _attrTimeoutController.dispose();
    _extraOptionsController.dispose();
    _extraFlagsController.dispose();
    super.dispose();
  }

  RcloneVfsOptions _collectVfsOptions() {
    return RcloneVfsOptions(
      cacheMode: _cacheMode,
      readOnly: _readOnly,
      dirCacheTime: _dirCacheTimeController.text.trim(),
      cacheMaxSize: _cacheMaxSizeController.text.trim(),
      cacheMaxAge: _cacheMaxAgeController.text.trim(),
      cacheMinFreeSpace: _cacheMinFreeSpaceController.text.trim(),
      writeBack: _writeBackController.text.trim(),
      chunkSize: _chunkSizeController.text.trim(),
      chunkSizeLimit: _chunkSizeLimitController.text.trim(),
      chunkStreams: int.tryParse(_chunkStreamsController.text.trim()) ?? 0,
      readAhead: _readAheadController.text.trim(),
      refresh: _refresh,
      noModTime: _noModTime,
      noChecksum: _noChecksum,
      fastFingerprint: _fastFingerprint,
      diskSpaceTotalSize: _diskSpaceTotalSizeController.text.trim(),
    );
  }

  RcloneMountOptions _collectMountOptions() {
    return RcloneMountOptions(
      volumeName: _volumeNameController.text.trim(),
      networkMode: _networkMode,
      allowOther: _allowOther,
      allowNonEmpty: _allowNonEmpty,
      attrTimeout: _attrTimeoutController.text.trim(),
      noAppleDouble: _noAppleDouble,
      noAppleXattr: _noAppleXattr,
      extraOptions: RcloneOptionUtils.splitTokens(_extraOptionsController.text),
      extraFlags: RcloneOptionUtils.splitTokens(_extraFlagsController.text),
    );
  }

  VirtualDiskState _buildDisk() {
    return VirtualDiskState(
      isMounted: false,
      name: _nameController.text.trim(),
      path: _pathController.text.trim(),
      mountPoint: _mountPointController.text.trim(),
      autoMount: _autoMount,
      vfsOptions: _collectVfsOptions(),
      mountOptions: _collectMountOptions(),
    );
  }

  void _applyPreset(RcloneMountPreset preset) {
    final vfs = RcloneOptionUtils.presetVfsOptions(preset);
    if (vfs == null) return;
    setState(() {
      _cacheMode = vfs.cacheMode;
      _readOnly = vfs.readOnly;
      _dirCacheTimeController.text = vfs.dirCacheTime;
      _cacheMaxSizeController.text = vfs.cacheMaxSize;
      _cacheMaxAgeController.text = vfs.cacheMaxAge;
      _cacheMinFreeSpaceController.text = vfs.cacheMinFreeSpace;
      _writeBackController.text = vfs.writeBack;
      _chunkSizeController.text = vfs.chunkSize;
      _chunkSizeLimitController.text = vfs.chunkSizeLimit;
      _chunkStreamsController.text = vfs.chunkStreams.toString();
      _readAheadController.text = vfs.readAhead;
      _refresh = vfs.refresh;
      _noModTime = vfs.noModTime;
      _noChecksum = vfs.noChecksum;
      _fastFingerprint = vfs.fastFingerprint;
      _diskSpaceTotalSizeController.text = vfs.diskSpaceTotalSize;
    });
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      final nextDisk = _buildDisk();
      final notifier = ref.read(rcloneProvider.notifier);
      if (widget.isEdit) {
        notifier.modify(nextDisk);
      } else {
        notifier.add(nextDisk);
      }
      Navigator.pop(context);
    }
  }

  String? _validateDuration(String? value) {
    if (value == null || !RcloneOptionUtils.isValidDuration(value)) {
      return context.t.rcloneOperation.createVdisk.invalidDuration;
    }
    return null;
  }

  String? _validateSize(String? value, {bool allowOff = true}) {
    if (value == null ||
        !RcloneOptionUtils.isValidSize(value, allowOff: allowOff)) {
      return context.t.rcloneOperation.createVdisk.invalidSize;
    }
    return null;
  }

  String? _validateNonNegativeInt(String? value) {
    final n = int.tryParse((value ?? '').trim());
    if (n == null || n < 0) {
      return context.t.rcloneOperation.createVdisk.invalidInteger;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final vdiskT = t.rcloneOperation.createVdisk;
    final optT = vdiskT.options;
    final secT = vdiskT.sections;
    final presetT = vdiskT.presets;
    final drives = ref.watch(rcloneProvider.select((s) => s.alistRoot));
    final driveEntries = [
      for (final drive in drives)
        DropdownMenuEntry<String>(value: drive, label: drive),
    ];

    final currentPreset = RcloneOptionUtils.detectPreset(_collectVfsOptions());
    final isWindows = Platform.isWindows;
    final isMacOS = Platform.isMacOS;
    final isLinux = Platform.isLinux;
    final cacheEnabled = _cacheMode != VfsCacheMode.off;

    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: Text(widget.isEdit ? vdiskT.editTitle : vdiskT.title),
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
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 24, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Form(
                key: _formKey,
                onChanged: () => setState(() {}),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  Text(
                    vdiskT.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),

                  // 1. Basic Settings (independent of VFS presets)
                  _SectionHeader(title: secT.basic),
                  const SizedBox(height: 12),
                  if (isWindows || isMacOS)
                    _ResponsiveFieldRow(
                      left: TextFormField(
                        decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          labelText: vdiskT.name,
                          helperText: vdiskT.nameHint,
                          helperMaxLines: 3,
                          errorMaxLines: 2,
                          prefixIcon: const Icon(Icons.badge_outlined),
                          hintText: 'OneDrive',
                        ),
                        controller: _nameController,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return vdiskT.invalidName;
                          }
                          return null;
                        },
                        enabled: !widget.isEdit,
                      ),
                      right: TextFormField(
                        decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          labelText: optT.volumeName,
                          helperText: optT.volumeNameHint,
                          helperMaxLines: 3,
                          errorMaxLines: 2,
                          prefixIcon: const Icon(Icons.label_outline_rounded),
                        ),
                        controller: _volumeNameController,
                      ),
                    )
                  else
                    TextFormField(
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: vdiskT.name,
                        helperText: vdiskT.nameHint,
                        helperMaxLines: 3,
                        errorMaxLines: 2,
                        prefixIcon: const Icon(Icons.badge_outlined),
                        hintText: 'OneDrive',
                      ),
                      controller: _nameController,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return vdiskT.invalidName;
                        }
                        return null;
                      },
                      enabled: !widget.isEdit,
                    ),
                  const SizedBox(height: 16),
                  _ResponsiveFieldRow(
                    left: DropdownMenu<String>(
                      expandedInsets: EdgeInsets.zero,
                      initialSelection: widget.initialDisk?.path,
                      controller: _pathController,
                      leadingIcon: const Icon(Icons.folder_open_rounded),
                      label: Text(vdiskT.path),
                      hintText: 'onedrive',
                      helperText: vdiskT.pathHint,
                      dropdownMenuEntries: driveEntries,
                      enabled: !widget.isEdit,
                    ),
                    right: TextFormField(
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: vdiskT.mountPoint,
                        prefixIcon: const Icon(Icons.storage_rounded),
                        helperText: isWindows
                            ? vdiskT.mountPointWindowsHint
                            : vdiskT.mountPointUnixHint,
                        helperMaxLines: 3,
                        errorMaxLines: 2,
                        hintText: isWindows ? 'T' : '/Volumes/alist',
                      ),
                      controller: _mountPointController,
                      validator: (value) {
                        if (value == null ||
                            !RcloneOptionUtils.isValidMountPoint(value)) {
                          return vdiskT.invalidMountPoint;
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    secondary: const Icon(Icons.autorenew_rounded),
                    title: Text(vdiskT.enableAutoMount),
                    subtitle: Text(vdiskT.enableAutoMountHint),
                    value: _autoMount,
                    onChanged: (value) => setState(() => _autoMount = value),
                  ),
                  if (isWindows)
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      secondary: const Icon(Icons.lan_outlined),
                      title: Text(optT.networkMode),
                      subtitle: Text(optT.networkModeHint),
                      value: _networkMode,
                      onChanged: (value) =>
                          setState(() => _networkMode = value),
                    ),
                  const Divider(height: 32),

                  // 2. Presets
                  _SectionHeader(title: presetT.title),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in RcloneMountPreset.values)
                        ChoiceChip(
                          showCheckmark: false,
                          avatar: Icon(
                            switch (preset) {
                              RcloneMountPreset.streaming =>
                                Icons.play_circle_outline_rounded,
                              RcloneMountPreset.standard =>
                                Icons.sync_rounded,
                              RcloneMountPreset.readOnly =>
                                Icons.visibility_outlined,
                              RcloneMountPreset.custom => Icons.tune_rounded,
                            },
                            size: 18,
                          ),
                          label: Text(switch (preset) {
                            RcloneMountPreset.streaming => presetT.streaming,
                            RcloneMountPreset.standard => presetT.standard,
                            RcloneMountPreset.readOnly => presetT.readOnly,
                            RcloneMountPreset.custom => presetT.custom,
                          }),
                          selected: currentPreset == preset,
                          onSelected: preset == RcloneMountPreset.custom
                              ? null
                              : (selected) {
                                  if (selected) _applyPreset(preset);
                                },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    switch (currentPreset) {
                      RcloneMountPreset.streaming => presetT.streamingDesc,
                      RcloneMountPreset.standard => presetT.standardDesc,
                      RcloneMountPreset.readOnly => presetT.readOnlyDesc,
                      RcloneMountPreset.custom => presetT.customDesc,
                    },
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 20),

                  // 3. Common Mount & Cache Options
                  _SectionHeader(title: secT.common),
                  const SizedBox(height: 12),
                  Text(
                    optT.cacheMode,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    optT.cacheModeHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<VfsCacheMode>(
                    segments: const [
                      ButtonSegment(value: VfsCacheMode.off, label: Text('off')),
                      ButtonSegment(
                          value: VfsCacheMode.minimal, label: Text('minimal')),
                      ButtonSegment(
                          value: VfsCacheMode.writes, label: Text('writes')),
                      ButtonSegment(
                          value: VfsCacheMode.full, label: Text('full')),
                    ],
                    selected: {_cacheMode},
                    onSelectionChanged: (selection) {
                      setState(() => _cacheMode = selection.first);
                    },
                  ),
                  const SizedBox(height: 16),
                  _ResponsiveFieldRow(
                    left: TextFormField(
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: optT.cacheMaxSize,
                        helperText: optT.cacheMaxSizeHint,
                        helperMaxLines: 3,
                        errorMaxLines: 2,
                        hintText: '5G',
                      ),
                      controller: _cacheMaxSizeController,
                      enabled: cacheEnabled,
                      validator: cacheEnabled ? _validateSize : null,
                    ),
                    right: TextFormField(
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: optT.dirCacheTime,
                        helperText: optT.dirCacheTimeHint,
                        helperMaxLines: 3,
                        errorMaxLines: 2,
                        hintText: '5m',
                      ),
                      controller: _dirCacheTimeController,
                      validator: _validateDuration,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    secondary: const Icon(Icons.lock_outline_rounded),
                    title: Text(optT.readOnly),
                    subtitle: Text(optT.readOnlyHint),
                    value: _readOnly,
                    onChanged: (value) => setState(() => _readOnly = value),
                  ),
                  const SizedBox(height: 12),

                  // 3. Advanced VFS Performance
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      leading: const Icon(Icons.speed_rounded),
                      title: Text(secT.advancedVfs),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      children: [
                        _ResponsiveFieldRow(
                          left: TextFormField(
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: optT.cacheMaxAge,
                              helperText: optT.cacheMaxAgeHint,
                              helperMaxLines: 3,
                              errorMaxLines: 2,
                              hintText: '1h',
                            ),
                            controller: _cacheMaxAgeController,
                            enabled: cacheEnabled,
                            validator:
                                cacheEnabled ? _validateDuration : null,
                          ),
                          right: TextFormField(
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: optT.cacheMinFreeSpace,
                              helperText: optT.cacheMinFreeSpaceHint,
                              helperMaxLines: 3,
                              errorMaxLines: 2,
                              hintText: 'off',
                            ),
                            controller: _cacheMinFreeSpaceController,
                            enabled: cacheEnabled,
                            validator: cacheEnabled ? _validateSize : null,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ResponsiveFieldRow(
                          left: TextFormField(
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: optT.writeBack,
                              helperText: optT.writeBackHint,
                              helperMaxLines: 3,
                              errorMaxLines: 2,
                              hintText: '5s',
                            ),
                            controller: _writeBackController,
                            enabled: cacheEnabled,
                            validator:
                                cacheEnabled ? _validateDuration : null,
                          ),
                          right: TextFormField(
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: optT.readAhead,
                              helperText: optT.readAheadHint,
                              helperMaxLines: 3,
                              errorMaxLines: 2,
                              hintText: '0',
                            ),
                            controller: _readAheadController,
                            enabled: _cacheMode == VfsCacheMode.full,
                            validator: _cacheMode == VfsCacheMode.full
                                ? (v) => _validateSize(v, allowOff: false)
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ResponsiveFieldRow(
                          left: TextFormField(
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: optT.chunkSize,
                              helperText: optT.chunkSizeHint,
                              helperMaxLines: 3,
                              errorMaxLines: 2,
                              hintText: '128M',
                            ),
                            controller: _chunkSizeController,
                            validator: _validateSize,
                          ),
                          right: TextFormField(
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: optT.chunkSizeLimit,
                              helperText: optT.chunkSizeLimitHint,
                              helperMaxLines: 3,
                              errorMaxLines: 2,
                              hintText: 'off',
                            ),
                            controller: _chunkSizeLimitController,
                            validator: _validateSize,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ResponsiveFieldRow(
                          left: TextFormField(
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: optT.chunkStreams,
                              helperText: optT.chunkStreamsHint,
                              helperMaxLines: 3,
                              errorMaxLines: 2,
                              hintText: '0',
                            ),
                            controller: _chunkStreamsController,
                            keyboardType: TextInputType.number,
                            validator: _validateNonNegativeInt,
                          ),
                          right: TextFormField(
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: optT.diskSpaceTotalSize,
                              helperText: optT.diskSpaceTotalSizeHint,
                              helperMaxLines: 3,
                              errorMaxLines: 2,
                              hintText: 'off',
                            ),
                            controller: _diskSpaceTotalSizeController,
                            validator: _validateSize,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(optT.refresh),
                          subtitle: Text(optT.refreshHint),
                          value: _refresh,
                          onChanged: (v) => setState(() => _refresh = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(optT.noModTime),
                          subtitle: Text(optT.noModTimeHint),
                          value: _noModTime,
                          onChanged: (v) => setState(() => _noModTime = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(optT.noChecksum),
                          subtitle: Text(optT.noChecksumHint),
                          value: _noChecksum,
                          onChanged: (v) => setState(() => _noChecksum = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(optT.fastFingerprint),
                          subtitle: Text(optT.fastFingerprintHint),
                          value: _fastFingerprint,
                          onChanged: (v) =>
                              setState(() => _fastFingerprint = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 4. Platform & FUSE/WinFsp Options
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      leading: const Icon(Icons.devices_rounded),
                      title: Text(secT.platformFuse),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      children: [
                        if (isLinux || isMacOS) ...[
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(optT.allowOther),
                            subtitle: Text(optT.allowOtherHint),
                            value: _allowOther,
                            onChanged: (v) => setState(() => _allowOther = v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(optT.allowNonEmpty),
                            subtitle: Text(optT.allowNonEmptyHint),
                            value: _allowNonEmpty,
                            onChanged: (v) =>
                                setState(() => _allowNonEmpty = v),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: optT.attrTimeout,
                              helperText: optT.attrTimeoutHint,
                              helperMaxLines: 3,
                              errorMaxLines: 2,
                              hintText: '1s',
                            ),
                            controller: _attrTimeoutController,
                            validator: _validateDuration,
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (isMacOS) ...[
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(optT.noAppleDouble),
                            subtitle: Text(optT.noAppleDoubleHint),
                            value: _noAppleDouble,
                            onChanged: (v) =>
                                setState(() => _noAppleDouble = v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(optT.noAppleXattr),
                            subtitle: Text(optT.noAppleXattrHint),
                            value: _noAppleXattr,
                            onChanged: (v) => setState(() => _noAppleXattr = v),
                          ),
                          const SizedBox(height: 8),
                        ],
                        TextFormField(
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            labelText: optT.extraOptions,
                            helperText: optT.extraOptionsHint,
                            helperMaxLines: 3,
                            errorMaxLines: 2,
                            prefixIcon: const Icon(Icons.tune_rounded),
                          ),
                          controller: _extraOptionsController,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            labelText: optT.extraFlags,
                            helperText: optT.extraFlagsHint,
                            helperMaxLines: 3,
                            errorMaxLines: 2,
                            prefixIcon: const Icon(Icons.terminal_rounded),
                          ),
                          controller: _extraFlagsController,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 5. RC Payload Preview
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      leading: const Icon(Icons.data_object_rounded),
                      title: Text(secT.payloadPreview),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: SelectableText(
                            const JsonEncoder.withIndent('  ').convert(
                              RcloneOptionUtils.buildMountPayload(_buildDisk()),
                            ),
                            style: AlistHelperTheme.monospaceTextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
    );
  }
}

class _ResponsiveFieldRow extends StatelessWidget {
  const _ResponsiveFieldRow({
    required this.left,
    required this.right,
  });

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              const SizedBox(height: 16),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: 12),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}
