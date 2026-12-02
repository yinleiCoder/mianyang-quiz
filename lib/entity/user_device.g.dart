// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_device.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserDevice _$UserDeviceFromJson(Map<String, dynamic> json) => $checkedCreate(
  '_UserDevice',
  json,
  ($checkedConvert) {
    final val = _UserDevice(
      sessionId: $checkedConvert('session_id', (v) => v as String),
      deviceName: $checkedConvert('device_name', (v) => v as String? ?? ''),
      platform: $checkedConvert('platform', (v) => v as String? ?? ''),
      appVersion: $checkedConvert('app_version', (v) => v as String? ?? ''),
      ip: $checkedConvert('ip', (v) => v as String? ?? ''),
      userAgent: $checkedConvert('user_agent', (v) => v as String? ?? ''),
      createdAt: $checkedConvert(
        'created_at',
        (v) => v == null ? null : DateTime.parse(v as String),
      ),
      lastSeenAt: $checkedConvert(
        'last_seen_at',
        (v) => v == null ? null : DateTime.parse(v as String),
      ),
      isCurrent: $checkedConvert('is_current', (v) => v as bool? ?? false),
    );
    return val;
  },
  fieldKeyMap: const {
    'sessionId': 'session_id',
    'deviceName': 'device_name',
    'appVersion': 'app_version',
    'userAgent': 'user_agent',
    'createdAt': 'created_at',
    'lastSeenAt': 'last_seen_at',
    'isCurrent': 'is_current',
  },
);

Map<String, dynamic> _$UserDeviceToJson(_UserDevice instance) =>
    <String, dynamic>{
      'session_id': instance.sessionId,
      'device_name': instance.deviceName,
      'platform': instance.platform,
      'app_version': instance.appVersion,
      'ip': instance.ip,
      'user_agent': instance.userAgent,
      'created_at': instance.createdAt?.toIso8601String(),
      'last_seen_at': instance.lastSeenAt?.toIso8601String(),
      'is_current': instance.isCurrent,
    };
