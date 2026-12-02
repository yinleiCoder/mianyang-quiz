// 登录设备管理：本机身份采集 + 三个 RPC（注册 / 列举 / 下线，0159）。
//
// 迁移未执行时（PGRST202/42883）register 返回 true 静默跳过；列举与下线把
// 错误归一成 AppException，由设备页显示“服务端尚未升级，暂不可用”。
//
// 不引入 permission_handler：列设备/删会话都不需要系统权限。

import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';

class DeviceService {
  DeviceService(this._client);

  final SupabaseClient _client;

  _DeviceIdentity? _identity;

  /// 服务端没执行 0159（RPC 不存在）。设备页据此显示“尚未升级”，
  /// 而不是把空列表误当成“没有已登录设备”。
  bool _unsupported = false;

  bool get unsupported => _unsupported;

  /// 注册当前会话并刷新 last_seen_at。
  ///
  /// 返回 false = 当前会话已被其他设备删除（调用方应本地登出）。
  /// 迁移未执行时返回 true，让守卫静默跳过。
  Future<bool> register() async {
    try {
      final identity = _identity ?? await _loadIdentity();
      _identity = identity;
      final alive = await _client.rpc<bool>(
        'register_user_device',
        params: {
          'p_device_name': identity.name,
          'p_platform': identity.platform,
          'p_app_version': identity.version,
        },
      );
      return alive;
    } on PostgrestException catch (error) {
      if (_isMissingRpc(error)) return true;
      throw mapError(error);
    } catch (error) {
      throw mapError(error);
    }
  }

  Future<List<UserDevice>> listMine() async {
    try {
      final rows = await _client.rpc<List<dynamic>>('list_my_devices');
      _unsupported = false;
      return [
        for (final row in rows)
          UserDevice.fromJson((row as Map).cast<String, dynamic>()),
      ];
    } on PostgrestException catch (error) {
      if (_isMissingRpc(error)) {
        _unsupported = true;
        return const [];
      }
      throw mapError(error);
    } catch (error) {
      throw mapError(error);
    }
  }

  Future<bool> revoke(String sessionId) async {
    try {
      return await _client.rpc<bool>(
        'revoke_user_device',
        params: {'p_session_id': sessionId},
      );
    } catch (error) {
      throw mapError(error);
    }
  }

  Future<_DeviceIdentity> _loadIdentity() async {
    final package = await PackageInfo.fromPlatform();
    final version = package.buildNumber.isEmpty
        ? package.version
        : '${package.version}+${package.buildNumber}';

    if (Platform.isAndroid) {
      final android = await DeviceInfoPlugin().androidInfo;
      return _DeviceIdentity(
        name: _combine(
          android.manufacturer.trim(),
          android.model.trim(),
          fallback: 'Android 设备',
        ),
        platform: 'Android ${android.version.release}',
        version: version,
      );
    }
    if (Platform.isWindows) {
      final windows = await DeviceInfoPlugin().windowsInfo;
      final name = windows.computerName.trim();
      return _DeviceIdentity(
        name: name.isEmpty ? 'Windows 桌面端' : name,
        platform: 'Windows',
        version: version,
      );
    }
    return _DeviceIdentity(
      name: '客户端',
      platform: Platform.operatingSystem,
      version: version,
    );
  }

  static String _combine(
    String maker,
    String model, {
    required String fallback,
  }) {
    if (model.isEmpty) return maker.isEmpty ? fallback : maker;
    if (maker.isEmpty || model.toLowerCase().contains(maker.toLowerCase())) {
      return model;
    }
    return '$maker $model';
  }

  static bool _isMissingRpc(PostgrestException error) {
    final code = error.code ?? '';
    return code == 'PGRST202' ||
        code == '42883' ||
        error.message.contains('Could not find the function') ||
        error.message.contains('does not exist');
  }
}

class _DeviceIdentity {
  const _DeviceIdentity({
    required this.name,
    required this.platform,
    required this.version,
  });

  final String name;
  final String platform;
  final String version;
}
