import 'package:alisthelper/model/release_info.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

export 'package:alisthelper/model/release_info.dart' show UpgradeStatus;

part 'alist_state.freezed.dart';

@freezed
abstract class AlistState with _$AlistState {
  const factory AlistState({
    @Default(false) bool isRunning,
    @Default([]) List<String> output,
    @Default('http://localhost:5244') String url,
    @Default('v1.0.0') String currentVersion,
    @Default(UpgradeStatus.idle) UpgradeStatus upgradeStatus,
    @Default('') String alistArchitecture,
  }) = _AlistState;
}
