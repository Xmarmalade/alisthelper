import 'package:alisthelper/model/virtual_disk_state.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'rclone_state.freezed.dart';

@freezed
abstract class RcloneState with _$RcloneState {
  const factory RcloneState({
    @Default(false) bool isRunning,
    @Default([]) List<String> output,
    @Default('http://localhost:5572') String url,
    @Default([]) List<VirtualDiskState> vdList,
    @Default([]) List<String> remoteList,
    @Default('') String alistToken,
    @Default([]) List<String> alistRoot,
  }) = _RcloneState;
}
