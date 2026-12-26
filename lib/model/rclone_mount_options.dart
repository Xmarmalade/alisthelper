import 'package:freezed_annotation/freezed_annotation.dart';

part 'rclone_mount_options.freezed.dart';
part 'rclone_mount_options.g.dart';

enum VfsCacheMode {
  @JsonValue('off')
  off,
  @JsonValue('minimal')
  minimal,
  @JsonValue('writes')
  writes,
  @JsonValue('full')
  full,
}

enum RcloneMountPreset {
  streaming,
  standard,
  readOnly,
  custom,
}

@freezed
abstract class RcloneVfsOptions with _$RcloneVfsOptions {
  const factory RcloneVfsOptions({
    @Default(VfsCacheMode.writes) VfsCacheMode cacheMode,
    @Default(false) bool readOnly,
    @Default('5m') String dirCacheTime,
    @Default('off') String cacheMaxSize,
    @Default('1h') String cacheMaxAge,
    @Default('off') String cacheMinFreeSpace,
    @Default('5s') String writeBack,
    @Default('128M') String chunkSize,
    @Default('off') String chunkSizeLimit,
    @Default(0) int chunkStreams,
    @Default('0') String readAhead,
    @Default(false) bool refresh,
    @Default(false) bool noModTime,
    @Default(false) bool noChecksum,
    @Default(false) bool fastFingerprint,
    @Default('off') String diskSpaceTotalSize,
  }) = _RcloneVfsOptions;

  factory RcloneVfsOptions.fromJson(Map<String, dynamic> json) =>
      _$RcloneVfsOptionsFromJson(json);

  static const RcloneVfsOptions streamingPreset = RcloneVfsOptions(
    cacheMode: VfsCacheMode.full,
    dirCacheTime: '5m',
    cacheMaxSize: '10G',
    cacheMaxAge: '1h',
    chunkSize: '64M',
    readAhead: '128M',
  );

  static const RcloneVfsOptions standardPreset = RcloneVfsOptions(
    cacheMode: VfsCacheMode.writes,
    dirCacheTime: '5m',
    cacheMaxSize: '5G',
    cacheMaxAge: '1h',
    writeBack: '5s',
  );

  static const RcloneVfsOptions readOnlyPreset = RcloneVfsOptions(
    cacheMode: VfsCacheMode.off,
    readOnly: true,
    dirCacheTime: '10m',
  );
}

@freezed
abstract class RcloneMountOptions with _$RcloneMountOptions {
  const factory RcloneMountOptions({
    @Default('') String volumeName,
    @Default(false) bool networkMode,
    @Default(false) bool allowOther,
    @Default(false) bool allowNonEmpty,
    @Default('1s') String attrTimeout,
    @Default(true) bool noAppleDouble,
    @Default(false) bool noAppleXattr,
    @Default([]) List<String> extraOptions,
    @Default([]) List<String> extraFlags,
  }) = _RcloneMountOptions;

  factory RcloneMountOptions.fromJson(Map<String, dynamic> json) =>
      _$RcloneMountOptionsFromJson(json);
}
