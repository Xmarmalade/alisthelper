import 'package:alisthelper/model/release_info.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

export 'package:alisthelper/model/release_info.dart' show UpgradeStatus;

part 'updater_state.freezed.dart';

@freezed
abstract class UpdaterState with _$UpdaterState {
  const factory UpdaterState({
    @Default('v1.0.0') String rcloneCurrentVersion,
    @Default(UpgradeStatus.idle) UpgradeStatus upgradeStatus,
  }) = _UpdaterState;
}
