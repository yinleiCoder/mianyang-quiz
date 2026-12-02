// 登录设备管理的数据层（2026-12-02 / 0159）。
//
// 用假 HTTP 客户端走真实的 Supabase/PostgREST 链路，钉住：
//   · list_my_devices 的 snake_case 行能解析成 UserDevice；
//   · 迁移未执行（PGRST202）时 listMine 返回空并标记 unsupported，
//     页面才能显示“服务端尚未升级”而不是“没有设备”；
//   · revoke 把会话 id 原样传给 RPC。

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('listMine 解析 RPC 行', () async {
    final service = DeviceService(
      _client((request) async {
        return _jsonResponse(request, [
          {
            'session_id': 's1',
            'device_name': '小米 14',
            'platform': 'Android 14',
            'app_version': '1.0.0+1',
            'ip': '1.2.3.4',
            'user_agent': 'Dart/3.14 (dart:io)',
            'created_at': '2026-12-01T10:00:00Z',
            'last_seen_at': '2026-12-02T10:00:00Z',
            'is_current': true,
          },
        ]);
      }),
    );

    final devices = await service.listMine();

    expect(devices, hasLength(1));
    expect(devices.single.sessionId, 's1');
    expect(devices.single.deviceName, '小米 14');
    expect(devices.single.platform, 'Android 14');
    expect(devices.single.isCurrent, isTrue);
    expect(service.unsupported, isFalse);
  });

  test('迁移未执行：listMine 返回空并标记 unsupported', () async {
    final service = DeviceService(
      _client(
        (request) async => _error(
          request,
          404,
          'PGRST202',
          'Could not find the function public.list_my_devices',
        ),
      ),
    );

    final devices = await service.listMine();

    expect(devices, isEmpty);
    expect(service.unsupported, isTrue);
  });

  test('revoke 把会话 id 原样传给 RPC，并返回布尔', () async {
    Map<String, dynamic>? body;
    final service = DeviceService(
      _client((request) async {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return _jsonResponse(request, true);
      }),
    );

    final ok = await service.revoke('session-1');

    expect(ok, isTrue);
    expect(body, {'p_session_id': 'session-1'});
  });
}

SupabaseClient _client(
  Future<http.Response> Function(http.Request request) handler,
) {
  return SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_x',
    httpClient: MockClient(handler),
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
}

http.Response _jsonResponse(
  http.Request request,
  Object json, {
  int status = 200,
}) {
  return http.Response(
    jsonEncode(json),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
    request: request,
  );
}

http.Response _error(
  http.Request request,
  int status,
  String code,
  String message,
) {
  return _jsonResponse(request, {
    'code': code,
    'message': message,
    'details': null,
    'hint': null,
  }, status: status);
}
