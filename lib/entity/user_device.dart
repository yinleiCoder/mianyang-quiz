// 登录设备（public.user_devices + auth.sessions 的合并视图，0159）。
//
// 字段全部来自 list_my_devices()：
//   · device_name/platform/app_version 来自本表（旧会话可能为空，服务端已给兜底名）；
//   · ip/user_agent/created_at 来自 auth.sessions；
//   · is_current 由服务端拿 JWT 的 session_id 比较得出，客户端不要自己猜。

import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_device.freezed.dart';
part 'user_device.g.dart';

@freezed
abstract class UserDevice with _$UserDevice {
  const factory UserDevice({
    @JsonKey(name: 'session_id') required String sessionId,
    @JsonKey(name: 'device_name') @Default('') String deviceName,
    @Default('') String platform,
    @JsonKey(name: 'app_version') @Default('') String appVersion,
    @Default('') String ip,
    @JsonKey(name: 'user_agent') @Default('') String userAgent,
    @JsonKey(name: 'created_at') DateTime? createdAt,
    @JsonKey(name: 'last_seen_at') DateTime? lastSeenAt,
    @JsonKey(name: 'is_current') @Default(false) bool isCurrent,
  }) = _UserDevice;

  factory UserDevice.fromJson(Map<String, dynamic> json) =>
      _$UserDeviceFromJson(json);
}
