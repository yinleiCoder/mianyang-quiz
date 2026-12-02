// 登录设备管理页（2026-12-02 / 0159）：当前设备徽标、详情半屏、删除确认。
//
// 用 fake DeviceService 注入，不碰真实 RPC；AuthStore 只为页面构造，
// 本测试不删“当前设备”，所以不会触发真正的 signOut。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/pages.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('列表显示当前设备徽标；点设备进入详情并删除', (tester) async {
    final service = _FakeDeviceService([
      _device(
        sessionId: 's1',
        name: '小米 14',
        platform: 'Android 14',
        current: true,
      ),
      _device(sessionId: 's2', name: '我的电脑', platform: 'Windows'),
    ]);
    await _pump(tester, service);

    expect(find.text('小米 14'), findsOneWidget);
    expect(find.text('我的电脑'), findsOneWidget);
    expect(find.text('当前设备'), findsOneWidget);

    await tester.tap(find.text('我的电脑'));
    await tester.pumpAndSettle();

    expect(find.text('设备类型'), findsOneWidget);
    expect(find.text('Windows'), findsOneWidget);
    expect(find.text('删除该设备'), findsOneWidget);

    await tester.tap(find.text('删除该设备'));
    await tester.pumpAndSettle();

    expect(find.text('删除该设备？'), findsOneWidget);
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();

    expect(service.revoked, ['s2']);
    expect(find.text('已下线'), findsOneWidget);
    expect(find.text('我的电脑'), findsNothing);
  });

  testWidgets('迁移未执行时显示服务端尚未升级，而不是空列表', (tester) async {
    final service = _FakeDeviceService([])..unsupportedFlag = true;
    await _pump(tester, service);

    expect(find.text('服务端尚未升级'), findsOneWidget);
    expect(find.text('没有已登录设备'), findsNothing);
  });

  testWidgets('没有设备时显示空态', (tester) async {
    await _pump(tester, _FakeDeviceService([]));

    expect(find.text('没有已登录设备'), findsOneWidget);
  });
}

Future<void> _pump(WidgetTester tester, DeviceService service) async {
  final client = SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_x',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  final auth = AuthStore(AuthService(client), UserRepository(client));
  addTearDown(auth.dispose);

  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MultiProvider(
        providers: [
          Provider<DeviceService>.value(value: service),
          ChangeNotifierProvider<AuthStore>.value(value: auth),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const DevicesPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

UserDevice _device({
  required String sessionId,
  required String name,
  required String platform,
  bool current = false,
}) {
  return UserDevice(
    sessionId: sessionId,
    deviceName: name,
    platform: platform,
    appVersion: '1.0.0+1',
    ip: '1.2.3.4',
    createdAt: DateTime.utc(2026, 12, 1, 10),
    lastSeenAt: DateTime.now().toUtc(),
    isCurrent: current,
  );
}

class _FakeDeviceService extends DeviceService {
  _FakeDeviceService(this.devices) : super(_client());

  List<UserDevice> devices;
  final List<String> revoked = [];
  bool unsupportedFlag = false;

  @override
  bool get unsupported => unsupportedFlag;

  @override
  Future<List<UserDevice>> listMine() async => devices;

  @override
  Future<bool> revoke(String sessionId) async {
    revoked.add(sessionId);
    devices = devices.where((device) => device.sessionId != sessionId).toList();
    return true;
  }

  static SupabaseClient _client() => SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_x',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
}
