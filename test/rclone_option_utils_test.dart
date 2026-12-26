import 'package:alisthelper/model/rclone_mount_options.dart';
import 'package:alisthelper/model/virtual_disk_state.dart';
import 'package:alisthelper/utils/rclone_option_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RcloneOptionUtils duration parsing', () {
    test('parses standard durations into nanoseconds', () {
      expect(RcloneOptionUtils.parseDurationToNanos('0'), 0);
      expect(RcloneOptionUtils.parseDurationToNanos('500ms'), 500000000);
      expect(RcloneOptionUtils.parseDurationToNanos('5s'), 5000000000);
      expect(RcloneOptionUtils.parseDurationToNanos('5m'), 300000000000);
      expect(RcloneOptionUtils.parseDurationToNanos('1h'), 3600000000000);
      expect(RcloneOptionUtils.parseDurationToNanos('1h30m'), 5400000000000);
    });

    test('rejects invalid durations', () {
      expect(RcloneOptionUtils.parseDurationToNanos(''), isNull);
      expect(RcloneOptionUtils.parseDurationToNanos('abc'), isNull);
      expect(RcloneOptionUtils.parseDurationToNanos('-5s'), isNull);
      expect(RcloneOptionUtils.parseDurationToNanos('5m invalid'), isNull);
    });
  });

  group('RcloneOptionUtils size parsing', () {
    test('parses standard sizes and off', () {
      expect(RcloneOptionUtils.parseSizeToBytes('off'), -1);
      expect(RcloneOptionUtils.parseSizeToBytes('OFF'), -1);
      expect(RcloneOptionUtils.parseSizeToBytes('0'), 0);
      expect(RcloneOptionUtils.parseSizeToBytes('128Ki'), 128 * 1024);
      expect(RcloneOptionUtils.parseSizeToBytes('128M'), 128 * 1024 * 1024);
      expect(
        RcloneOptionUtils.parseSizeToBytes('10G'),
        10 * 1024 * 1024 * 1024,
      );
    });

    test('rejects invalid sizes', () {
      expect(RcloneOptionUtils.parseSizeToBytes(''), isNull);
      expect(RcloneOptionUtils.parseSizeToBytes('off', allowOff: false), isNull);
      expect(RcloneOptionUtils.parseSizeToBytes('10Z'), isNull);
    });
  });

  group('RcloneOptionUtils mountPoint resolution & validation', () {
    test('handles Windows drive letters, wildcard, folder and UNC paths', () {
      expect(RcloneOptionUtils.resolveMountPoint('t', isWindows: true), 'T:');
      expect(RcloneOptionUtils.resolveMountPoint('T:', isWindows: true), 'T:');
      expect(RcloneOptionUtils.resolveMountPoint('*', isWindows: true), '*');
      expect(
        RcloneOptionUtils.resolveMountPoint(r'C:\mnt\alist', isWindows: true),
        r'C:\mnt\alist',
      );
      expect(RcloneOptionUtils.isValidMountPoint('T', isWindows: true), isTrue);
      expect(RcloneOptionUtils.isValidMountPoint('*', isWindows: true), isTrue);
      expect(
        RcloneOptionUtils.isValidMountPoint(r'C:\mnt\alist', isWindows: true),
        isTrue,
      );
      expect(
        RcloneOptionUtils.isValidMountPoint(r'\\server\share', isWindows: true),
        isTrue,
      );
      expect(
        RcloneOptionUtils.isValidMountPoint('invalid', isWindows: true),
        isFalse,
      );
    });

    test('handles Unix mount paths', () {
      expect(
        RcloneOptionUtils.resolveMountPoint('/Volumes/alist', isWindows: false),
        '/Volumes/alist',
      );
      expect(
        RcloneOptionUtils.isValidMountPoint('/Volumes/alist', isWindows: false),
        isTrue,
      );
      expect(
        RcloneOptionUtils.isValidMountPoint('T', isWindows: false),
        isFalse,
      );
    });
  });

  group('RcloneOptionUtils RC payload and legacy migration', () {
    test('builds structured vfsOpt and mountOpt for Windows', () {
      const disk = VirtualDiskState(
        name: 'onedrive',
        path: 'onedrive',
        mountPoint: 't',
        vfsOptions: RcloneVfsOptions.streamingPreset,
        mountOptions: RcloneMountOptions(
          volumeName: 'MyOneDrive',
          networkMode: true,
          extraOptions: ['uid=1000'],
        ),
      );

      final payload = RcloneOptionUtils.buildMountPayload(
        disk,
        isWindows: true,
        isMacOS: false,
        isLinux: false,
      );

      expect(payload['fs'], 'onedrive:');
      expect(payload['mountPoint'], 'T:');

      final vfsOpt = payload['vfsOpt'] as Map<String, dynamic>;
      expect(vfsOpt['CacheMode'], 3);
      expect(vfsOpt['CacheMaxSize'], 10 * 1024 * 1024 * 1024);
      expect(vfsOpt['ChunkSize'], 64 * 1024 * 1024);
      expect(vfsOpt['ReadAhead'], 128 * 1024 * 1024);

      final mountOpt = payload['mountOpt'] as Map<String, dynamic>;
      expect(mountOpt['VolumeName'], 'MyOneDrive');
      expect(mountOpt['NetworkMode'], isTrue);
      expect(mountOpt['ExtraOptions'], ['uid=1000']);
      expect(mountOpt.containsKey('AllowOther'), isFalse);
    });

    test('migrates legacy extraFlags JSON into structured options', () {
      final legacyJson = <String, dynamic>{
        'isMounted': false,
        'extraFlags': [
          '--vfs-cache-mode writes',
          '--vfs-cache-max-size 2G',
          '--dir-cache-time 10m',
          '--read-only',
          '--network-mode',
          '--custom-fuse-flag',
        ],
        'mountPoint': 'T',
        'name': 'alist',
        'vendor': 'vendor',
        'path': 'ali',
        'autoMount': true,
      };

      final migrated = RcloneOptionUtils.fromPersistedJson(legacyJson);

      expect(migrated.extraFlags, isEmpty);
      expect(migrated.vfsOptions.cacheMode, VfsCacheMode.writes);
      expect(migrated.vfsOptions.cacheMaxSize, '2G');
      expect(migrated.vfsOptions.dirCacheTime, '10m');
      expect(migrated.vfsOptions.readOnly, isTrue);
      expect(migrated.mountOptions.networkMode, isTrue);
      expect(migrated.mountOptions.extraFlags, ['--custom-fuse-flag']);
    });
  });
}
