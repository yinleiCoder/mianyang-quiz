// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_device.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserDevice {

@JsonKey(name: 'session_id') String get sessionId;@JsonKey(name: 'device_name') String get deviceName; String get platform;@JsonKey(name: 'app_version') String get appVersion; String get ip;@JsonKey(name: 'user_agent') String get userAgent;@JsonKey(name: 'created_at') DateTime? get createdAt;@JsonKey(name: 'last_seen_at') DateTime? get lastSeenAt;@JsonKey(name: 'is_current') bool get isCurrent;
/// Create a copy of UserDevice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserDeviceCopyWith<UserDevice> get copyWith => _$UserDeviceCopyWithImpl<UserDevice>(this as UserDevice, _$identity);

  /// Serializes this UserDevice to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserDevice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserDevice&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.deviceName, _this.deviceName) || other.deviceName == _this.deviceName)&&(identical(other.platform, _this.platform) || other.platform == _this.platform)&&(identical(other.appVersion, _this.appVersion) || other.appVersion == _this.appVersion)&&(identical(other.ip, _this.ip) || other.ip == _this.ip)&&(identical(other.userAgent, _this.userAgent) || other.userAgent == _this.userAgent)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.lastSeenAt, _this.lastSeenAt) || other.lastSeenAt == _this.lastSeenAt)&&(identical(other.isCurrent, _this.isCurrent) || other.isCurrent == _this.isCurrent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserDevice;
  return Object.hash(runtimeType,_this.sessionId,_this.deviceName,_this.platform,_this.appVersion,_this.ip,_this.userAgent,_this.createdAt,_this.lastSeenAt,_this.isCurrent);
}

@override
String toString() {
  final _this = this as UserDevice;
  return 'UserDevice(sessionId: ${_this.sessionId}, deviceName: ${_this.deviceName}, platform: ${_this.platform}, appVersion: ${_this.appVersion}, ip: ${_this.ip}, userAgent: ${_this.userAgent}, createdAt: ${_this.createdAt}, lastSeenAt: ${_this.lastSeenAt}, isCurrent: ${_this.isCurrent})';
}


}

/// @nodoc
abstract mixin class $UserDeviceCopyWith<$Res>  {
  factory $UserDeviceCopyWith(UserDevice value, $Res Function(UserDevice) _then) = _$UserDeviceCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'session_id') String sessionId,@JsonKey(name: 'device_name') String deviceName, String platform,@JsonKey(name: 'app_version') String appVersion, String ip,@JsonKey(name: 'user_agent') String userAgent,@JsonKey(name: 'created_at') DateTime? createdAt,@JsonKey(name: 'last_seen_at') DateTime? lastSeenAt,@JsonKey(name: 'is_current') bool isCurrent
});




}
/// @nodoc
class _$UserDeviceCopyWithImpl<$Res>
    implements $UserDeviceCopyWith<$Res> {
  _$UserDeviceCopyWithImpl(this._self, this._then);

  final UserDevice _self;
  final $Res Function(UserDevice) _then;

/// Create a copy of UserDevice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? deviceName = null,Object? platform = null,Object? appVersion = null,Object? ip = null,Object? userAgent = null,Object? createdAt = freezed,Object? lastSeenAt = freezed,Object? isCurrent = null,}) {
  return _then(UserDevice(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,deviceName: null == deviceName ? _self.deviceName : deviceName // ignore: cast_nullable_to_non_nullable
as String,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as String,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,ip: null == ip ? _self.ip : ip // ignore: cast_nullable_to_non_nullable
as String,userAgent: null == userAgent ? _self.userAgent : userAgent // ignore: cast_nullable_to_non_nullable
as String,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastSeenAt: freezed == lastSeenAt ? _self.lastSeenAt : lastSeenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,isCurrent: null == isCurrent ? _self.isCurrent : isCurrent // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [UserDevice].
extension UserDevicePatterns on UserDevice {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserDevice value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserDevice() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserDevice value)  $default,){
final _that = this;
switch (_that) {
case _UserDevice():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserDevice value)?  $default,){
final _that = this;
switch (_that) {
case _UserDevice() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'session_id')  String sessionId, @JsonKey(name: 'device_name')  String deviceName,  String platform, @JsonKey(name: 'app_version')  String appVersion,  String ip, @JsonKey(name: 'user_agent')  String userAgent, @JsonKey(name: 'created_at')  DateTime? createdAt, @JsonKey(name: 'last_seen_at')  DateTime? lastSeenAt, @JsonKey(name: 'is_current')  bool isCurrent)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserDevice() when $default != null:
return $default(_that.sessionId,_that.deviceName,_that.platform,_that.appVersion,_that.ip,_that.userAgent,_that.createdAt,_that.lastSeenAt,_that.isCurrent);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'session_id')  String sessionId, @JsonKey(name: 'device_name')  String deviceName,  String platform, @JsonKey(name: 'app_version')  String appVersion,  String ip, @JsonKey(name: 'user_agent')  String userAgent, @JsonKey(name: 'created_at')  DateTime? createdAt, @JsonKey(name: 'last_seen_at')  DateTime? lastSeenAt, @JsonKey(name: 'is_current')  bool isCurrent)  $default,) {final _that = this;
switch (_that) {
case _UserDevice():
return $default(_that.sessionId,_that.deviceName,_that.platform,_that.appVersion,_that.ip,_that.userAgent,_that.createdAt,_that.lastSeenAt,_that.isCurrent);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'session_id')  String sessionId, @JsonKey(name: 'device_name')  String deviceName,  String platform, @JsonKey(name: 'app_version')  String appVersion,  String ip, @JsonKey(name: 'user_agent')  String userAgent, @JsonKey(name: 'created_at')  DateTime? createdAt, @JsonKey(name: 'last_seen_at')  DateTime? lastSeenAt, @JsonKey(name: 'is_current')  bool isCurrent)?  $default,) {final _that = this;
switch (_that) {
case _UserDevice() when $default != null:
return $default(_that.sessionId,_that.deviceName,_that.platform,_that.appVersion,_that.ip,_that.userAgent,_that.createdAt,_that.lastSeenAt,_that.isCurrent);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserDevice implements UserDevice {
  const _UserDevice({@JsonKey(name: 'session_id') required this.sessionId, @JsonKey(name: 'device_name') this.deviceName = '', this.platform = '', @JsonKey(name: 'app_version') this.appVersion = '', this.ip = '', @JsonKey(name: 'user_agent') this.userAgent = '', @JsonKey(name: 'created_at') this.createdAt, @JsonKey(name: 'last_seen_at') this.lastSeenAt, @JsonKey(name: 'is_current') this.isCurrent = false});
  factory _UserDevice.fromJson(Map<String, dynamic> json) => _$UserDeviceFromJson(json);

@override@JsonKey(name: 'session_id') final  String sessionId;
@override@JsonKey(name: 'device_name') final  String deviceName;
@override@JsonKey() final  String platform;
@override@JsonKey(name: 'app_version') final  String appVersion;
@override@JsonKey() final  String ip;
@override@JsonKey(name: 'user_agent') final  String userAgent;
@override@JsonKey(name: 'created_at') final  DateTime? createdAt;
@override@JsonKey(name: 'last_seen_at') final  DateTime? lastSeenAt;
@override@JsonKey(name: 'is_current') final  bool isCurrent;

/// Create a copy of UserDevice
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserDeviceCopyWith<_UserDevice> get copyWith => __$UserDeviceCopyWithImpl<_UserDevice>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserDeviceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserDevice&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.deviceName, deviceName) || other.deviceName == deviceName)&&(identical(other.platform, platform) || other.platform == platform)&&(identical(other.appVersion, appVersion) || other.appVersion == appVersion)&&(identical(other.ip, ip) || other.ip == ip)&&(identical(other.userAgent, userAgent) || other.userAgent == userAgent)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.lastSeenAt, lastSeenAt) || other.lastSeenAt == lastSeenAt)&&(identical(other.isCurrent, isCurrent) || other.isCurrent == isCurrent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,deviceName,platform,appVersion,ip,userAgent,createdAt,lastSeenAt,isCurrent);
}

@override
String toString() {
    return 'UserDevice(sessionId: $sessionId, deviceName: $deviceName, platform: $platform, appVersion: $appVersion, ip: $ip, userAgent: $userAgent, createdAt: $createdAt, lastSeenAt: $lastSeenAt, isCurrent: $isCurrent)';
}


}

/// @nodoc
abstract mixin class _$UserDeviceCopyWith<$Res> implements $UserDeviceCopyWith<$Res> {
  factory _$UserDeviceCopyWith(_UserDevice value, $Res Function(_UserDevice) _then) = __$UserDeviceCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'session_id') String sessionId,@JsonKey(name: 'device_name') String deviceName, String platform,@JsonKey(name: 'app_version') String appVersion, String ip,@JsonKey(name: 'user_agent') String userAgent,@JsonKey(name: 'created_at') DateTime? createdAt,@JsonKey(name: 'last_seen_at') DateTime? lastSeenAt,@JsonKey(name: 'is_current') bool isCurrent
});




}
/// @nodoc
class __$UserDeviceCopyWithImpl<$Res>
    implements _$UserDeviceCopyWith<$Res> {
  __$UserDeviceCopyWithImpl(this._self, this._then);

  final _UserDevice _self;
  final $Res Function(_UserDevice) _then;

/// Create a copy of UserDevice
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? deviceName = null,Object? platform = null,Object? appVersion = null,Object? ip = null,Object? userAgent = null,Object? createdAt = freezed,Object? lastSeenAt = freezed,Object? isCurrent = null,}) {
  return _then(_UserDevice(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,deviceName: null == deviceName ? _self.deviceName : deviceName // ignore: cast_nullable_to_non_nullable
as String,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as String,appVersion: null == appVersion ? _self.appVersion : appVersion // ignore: cast_nullable_to_non_nullable
as String,ip: null == ip ? _self.ip : ip // ignore: cast_nullable_to_non_nullable
as String,userAgent: null == userAgent ? _self.userAgent : userAgent // ignore: cast_nullable_to_non_nullable
as String,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastSeenAt: freezed == lastSeenAt ? _self.lastSeenAt : lastSeenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,isCurrent: null == isCurrent ? _self.isCurrent : isCurrent // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
