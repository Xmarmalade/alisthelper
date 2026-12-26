import 'dart:io';

import 'package:alisthelper/model/rclone_mount_options.dart';
import 'package:alisthelper/model/virtual_disk_state.dart';

/// Utilities for parsing, validating, migrating, and serializing rclone mount
/// options for the rclone Remote Control (RC) `/mount/mount` API.
class RcloneOptionUtils {
  static final RegExp _durationTokenPattern =
      RegExp(r'(\d+(?:\.\d+)?)(ns|us|µs|ms|s|m|h|d|w|M|y)');

  static final RegExp _sizePattern = RegExp(
    r'^(\d+(?:\.\d+)?)\s*(b|k|ki|kb|kib|m|mi|mb|mib|g|gi|gb|gib|t|ti|tb|tib|p|pi|pb|pib)?$',
    caseSensitive: false,
  );

  static final RegExp _driveLetterOnly = RegExp(r'^[A-Za-z]$');
  static final RegExp _driveLetterWithColon = RegExp(r'^[A-Za-z]:$');

  /// Detects which preset matches [vfs], or [RcloneMountPreset.custom].
  static RcloneMountPreset detectPreset(RcloneVfsOptions vfs) {
    if (vfs == RcloneVfsOptions.streamingPreset) {
      return RcloneMountPreset.streaming;
    }
    if (vfs == RcloneVfsOptions.standardPreset) {
      return RcloneMountPreset.standard;
    }
    if (vfs == RcloneVfsOptions.readOnlyPreset) {
      return RcloneMountPreset.readOnly;
    }
    return RcloneMountPreset.custom;
  }

  /// Returns the preset [RcloneVfsOptions] for [preset], or null for custom.
  static RcloneVfsOptions? presetVfsOptions(RcloneMountPreset preset) {
    return switch (preset) {
      RcloneMountPreset.streaming => RcloneVfsOptions.streamingPreset,
      RcloneMountPreset.standard => RcloneVfsOptions.standardPreset,
      RcloneMountPreset.readOnly => RcloneVfsOptions.readOnlyPreset,
      RcloneMountPreset.custom => null,
    };
  }

  /// Parses an rclone duration string (e.g. `5m`, `1h30m`, `500ms`, `0`) into
  /// nanoseconds for Go's `time.Duration` JSON representation.
  /// Returns `null` if invalid.
  static int? parseDurationToNanos(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed == '0') return 0;

    final plainSeconds = double.tryParse(trimmed);
    if (plainSeconds != null) {
      if (plainSeconds < 0) return null;
      return (plainSeconds * 1e9).round();
    }

    final matches = _durationTokenPattern.allMatches(trimmed).toList();
    if (matches.isEmpty) return null;

    // Ensure the entire string is covered by valid tokens.
    final reconstructed = matches.map((m) => m.group(0)!).join();
    if (reconstructed != trimmed) return null;

    double totalNanos = 0;
    for (final match in matches) {
      final value = double.tryParse(match.group(1)!);
      final unit = match.group(2)!;
      if (value == null || value < 0) return null;
      final multiplier = switch (unit) {
        'ns' => 1.0,
        'us' || 'µs' => 1e3,
        'ms' => 1e6,
        's' => 1e9,
        'm' => 60 * 1e9,
        'h' => 3600 * 1e9,
        'd' => 86400 * 1e9,
        'w' => 7 * 86400 * 1e9,
        'M' => 30 * 86400 * 1e9,
        'y' => 365 * 86400 * 1e9,
        _ => 0.0,
      };
      totalNanos += value * multiplier;
    }
    return totalNanos.round();
  }

  /// Parses an rclone SizeSuffix string (e.g. `128M`, `10G`, `128Ki`, `off`, `0`)
  /// into bytes (`-1` for `off`). Returns `null` if invalid.
  static int? parseSizeToBytes(String input, {bool allowOff = true}) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.toLowerCase() == 'off' || trimmed == '-1') {
      return allowOff ? -1 : null;
    }
    if (trimmed == '0') return 0;

    final match = _sizePattern.firstMatch(trimmed);
    if (match == null) return null;

    final value = double.tryParse(match.group(1)!);
    if (value == null || value < 0) return null;

    final unit = (match.group(2) ?? 'k').toLowerCase();
    final multiplier = switch (unit) {
      'b' => 1.0,
      'k' || 'ki' || 'kb' || 'kib' => 1024.0,
      'm' || 'mi' || 'mb' || 'mib' => 1024.0 * 1024,
      'g' || 'gi' || 'gb' || 'gib' => 1024.0 * 1024 * 1024,
      't' || 'ti' || 'tb' || 'tib' => 1024.0 * 1024 * 1024 * 1024,
      'p' || 'pi' || 'pb' || 'pib' => 1024.0 * 1024 * 1024 * 1024 * 1024,
      _ => 0.0,
    };
    if (multiplier == 0.0) return null;
    return (value * multiplier).round();
  }

  static bool isValidDuration(String input) =>
      parseDurationToNanos(input) != null;

  static bool isValidSize(String input, {bool allowOff = true}) =>
      parseSizeToBytes(input, allowOff: allowOff) != null;

  /// Resolves the mount point path for rclone based on the current OS.
  static String resolveMountPoint(String raw, {bool? isWindows}) {
    final trimmed = raw.trim();
    final win = isWindows ?? Platform.isWindows;
    if (!win) {
      return trimmed;
    }
    if (trimmed == '*') {
      return '*';
    }
    if (_driveLetterOnly.hasMatch(trimmed)) {
      return '${trimmed.toUpperCase()}:';
    }
    if (_driveLetterWithColon.hasMatch(trimmed)) {
      return trimmed.toUpperCase();
    }
    return trimmed;
  }

  /// Formats mount point for concise UI display.
  static String displayMountPoint(String raw, {bool? isWindows}) {
    return resolveMountPoint(raw, isWindows: isWindows);
  }

  /// Validates mount point syntax for the current OS.
  static bool isValidMountPoint(String raw, {bool? isWindows}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final win = isWindows ?? Platform.isWindows;
    if (win) {
      if (trimmed == '*') return true;
      if (_driveLetterOnly.hasMatch(trimmed)) return true;
      if (_driveLetterWithColon.hasMatch(trimmed)) return true;
      // Allow Windows directory path (e.g. C:\mnt\alist) or UNC path (\\server\share)
      if (trimmed.startsWith(r'\\') ||
          RegExp(r'^[A-Za-z]:[\\/].+').hasMatch(trimmed)) {
        return true;
      }
      return false;
    }
    // Linux / macOS: must be a filesystem path
    return trimmed.startsWith('/') || trimmed.startsWith('~');
  }

  /// Splits comma/newline/whitespace-separated flag or option tokens.
  static List<String> splitTokens(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return [];
    return trimmed
        .split(RegExp(r'[\r\n,]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Builds the `vfsOpt` JSON map for rclone RC `/mount/mount`.
  static Map<String, dynamic> buildVfsOpt(RcloneVfsOptions vfs) {
    final opt = <String, dynamic>{
      'CacheMode': vfs.cacheMode.index,
      'ReadOnly': vfs.readOnly,
    };

    final dirCacheNanos = parseDurationToNanos(vfs.dirCacheTime);
    if (dirCacheNanos != null) {
      opt['DirCacheTime'] = dirCacheNanos;
    }

    if (vfs.cacheMode != VfsCacheMode.off) {
      final maxSize = parseSizeToBytes(vfs.cacheMaxSize);
      if (maxSize != null) {
        opt['CacheMaxSize'] = maxSize;
      }
      final maxAge = parseDurationToNanos(vfs.cacheMaxAge);
      if (maxAge != null) {
        opt['CacheMaxAge'] = maxAge;
      }
      final minFree = parseSizeToBytes(vfs.cacheMinFreeSpace);
      if (minFree != null && minFree >= 0) {
        opt['CacheMinFreeSpace'] = minFree;
      }
      final writeBack = parseDurationToNanos(vfs.writeBack);
      if (writeBack != null) {
        opt['WriteBack'] = writeBack;
      }
    }

    final chunkSize = parseSizeToBytes(vfs.chunkSize);
    if (chunkSize != null) {
      opt['ChunkSize'] = chunkSize < 0 ? 0 : chunkSize;
    }

    final chunkLimit = parseSizeToBytes(vfs.chunkSizeLimit);
    if (chunkLimit != null) {
      opt['ChunkSizeLimit'] = chunkLimit;
    }

    if (vfs.chunkStreams > 0) {
      opt['ChunkStreams'] = vfs.chunkStreams;
    }

    if (vfs.cacheMode == VfsCacheMode.full) {
      final readAhead = parseSizeToBytes(vfs.readAhead, allowOff: false);
      if (readAhead != null && readAhead > 0) {
        opt['ReadAhead'] = readAhead;
      }
    }

    if (vfs.refresh) opt['Refresh'] = true;
    if (vfs.noModTime) opt['NoModTime'] = true;
    if (vfs.noChecksum) opt['NoChecksum'] = true;
    if (vfs.fastFingerprint) opt['FastFingerprint'] = true;

    final diskTotal = parseSizeToBytes(vfs.diskSpaceTotalSize);
    if (diskTotal != null && diskTotal >= 0) {
      opt['DiskSpaceTotalSize'] = diskTotal;
    }

    return opt;
  }

  /// Builds the `mountOpt` JSON map for rclone RC `/mount/mount`.
  static Map<String, dynamic> buildMountOpt(
    VirtualDiskState vd, {
    bool? isWindows,
    bool? isMacOS,
    bool? isLinux,
  }) {
    final win = isWindows ?? Platform.isWindows;
    final mac = isMacOS ?? Platform.isMacOS;
    final linux = isLinux ?? Platform.isLinux;
    final mount = vd.mountOptions;

    final volumeName = mount.volumeName.trim().isEmpty
        ? vd.name.toUpperCase()
        : mount.volumeName.trim();

    final opt = <String, dynamic>{
      'ExtraFlags': mount.extraFlags,
      'ExtraOptions': mount.extraOptions,
    };

    if (win || mac) {
      opt['VolumeName'] = volumeName;
    }

    if (win && mount.networkMode) {
      opt['NetworkMode'] = true;
    }

    if (linux || mac) {
      if (mount.allowOther) opt['AllowOther'] = true;
      if (mount.allowNonEmpty) opt['AllowNonEmpty'] = true;
      final attrTimeout = parseDurationToNanos(mount.attrTimeout);
      if (attrTimeout != null) {
        opt['AttrTimeout'] = attrTimeout;
      }
    }

    if (mac) {
      opt['NoAppleDouble'] = mount.noAppleDouble;
      if (mount.noAppleXattr) opt['NoAppleXattr'] = true;
    }

    return opt;
  }

  /// Builds the full RC `/mount/mount` request payload.
  static Map<String, dynamic> buildMountPayload(
    VirtualDiskState vd, {
    bool? isWindows,
    bool? isMacOS,
    bool? isLinux,
  }) {
    return {
      'fs': '${vd.name}:',
      'mountPoint': resolveMountPoint(vd.mountPoint, isWindows: isWindows),
      'mountType': '',
      'vfsOpt': buildVfsOpt(vd.vfsOptions),
      'mountOpt': buildMountOpt(
        vd,
        isWindows: isWindows,
        isMacOS: isMacOS,
        isLinux: isLinux,
      ),
    };
  }

  /// Deserializes a persisted [VirtualDiskState] JSON map and migrates legacy
  /// `extraFlags` entries into structured `vfsOptions` / `mountOptions`.
  static VirtualDiskState fromPersistedJson(Map<String, dynamic> json) {
    final hasStructuredOptions =
        json.containsKey('vfsOptions') || json.containsKey('mountOptions');
    final disk = VirtualDiskState.fromJson(json);

    if (hasStructuredOptions || disk.extraFlags.isEmpty) {
      return disk;
    }

    // Legacy migration: parse known CLI flags out of extraFlags.
    var vfs = const RcloneVfsOptions(cacheMode: VfsCacheMode.off);
    var mount = const RcloneMountOptions();
    final remainingFuseFlags = <String>[];

    for (final rawFlag in disk.extraFlags) {
      final parts = rawFlag.trim().split(RegExp(r'\s+'));
      if (parts.isEmpty || parts.first.isEmpty) continue;
      final flag = parts.first;
      final value = parts.length > 1 ? parts.sublist(1).join(' ') : null;

      switch (flag) {
        case '--vfs-cache-mode':
          if (value != null) {
            vfs = vfs.copyWith(cacheMode: _parseCacheMode(value));
          }
        case '--vfs-cache-max-size':
          if (value != null) vfs = vfs.copyWith(cacheMaxSize: value);
        case '--vfs-cache-max-age':
          if (value != null) vfs = vfs.copyWith(cacheMaxAge: value);
        case '--vfs-cache-min-free-space':
          if (value != null) vfs = vfs.copyWith(cacheMinFreeSpace: value);
        case '--vfs-write-back':
          if (value != null) vfs = vfs.copyWith(writeBack: value);
        case '--dir-cache-time':
          if (value != null) vfs = vfs.copyWith(dirCacheTime: value);
        case '--vfs-read-chunk-size':
          if (value != null) vfs = vfs.copyWith(chunkSize: value);
        case '--vfs-read-chunk-size-limit':
          if (value != null) vfs = vfs.copyWith(chunkSizeLimit: value);
        case '--vfs-read-chunk-streams':
          final n = int.tryParse(value ?? '');
          if (n != null) vfs = vfs.copyWith(chunkStreams: n);
        case '--vfs-read-ahead':
          if (value != null) vfs = vfs.copyWith(readAhead: value);
        case '--vfs-disk-space-total-size':
          if (value != null) vfs = vfs.copyWith(diskSpaceTotalSize: value);
        case '--read-only':
          vfs = vfs.copyWith(readOnly: true);
        case '--vfs-refresh':
          vfs = vfs.copyWith(refresh: true);
        case '--no-modtime':
          vfs = vfs.copyWith(noModTime: true);
        case '--no-checksum':
          vfs = vfs.copyWith(noChecksum: true);
        case '--vfs-fast-fingerprint':
          vfs = vfs.copyWith(fastFingerprint: true);
        case '--network-mode':
          mount = mount.copyWith(networkMode: true);
        case '--allow-other':
          mount = mount.copyWith(allowOther: true);
        case '--allow-non-empty':
          mount = mount.copyWith(allowNonEmpty: true);
        case '--attr-timeout':
          if (value != null) mount = mount.copyWith(attrTimeout: value);
        case '--volname':
          if (value != null) mount = mount.copyWith(volumeName: value);
        case '--noapplexattr':
          mount = mount.copyWith(noAppleXattr: true);
        default:
          remainingFuseFlags.add(rawFlag);
      }
    }

    if (remainingFuseFlags.isNotEmpty) {
      mount = mount.copyWith(extraFlags: remainingFuseFlags);
    }

    return disk.copyWith(
      vfsOptions: vfs,
      mountOptions: mount,
      extraFlags: const [],
    );
  }

  static VfsCacheMode _parseCacheMode(String value) {
    return switch (value.trim().toLowerCase()) {
      'minimal' || '1' => VfsCacheMode.minimal,
      'writes' || '2' => VfsCacheMode.writes,
      'full' || '3' => VfsCacheMode.full,
      _ => VfsCacheMode.off,
    };
  }

  /// Concise summary string for the disk list card.
  static String buildSummary(VirtualDiskState vd, {bool? isWindows}) {
    final mp = displayMountPoint(vd.mountPoint, isWindows: isWindows);
    final tags = <String>[
      'cache: ${vd.vfsOptions.cacheMode.name}',
      if (vd.vfsOptions.readOnly) 'RO',
      if (vd.mountOptions.networkMode) 'network',
      if (vd.vfsOptions.cacheMode != VfsCacheMode.off &&
          vd.vfsOptions.cacheMaxSize.toLowerCase() != 'off')
        'max: ${vd.vfsOptions.cacheMaxSize}',
    ];
    return '$mp  /${vd.path}  (${tags.join(', ')})';
  }
}
