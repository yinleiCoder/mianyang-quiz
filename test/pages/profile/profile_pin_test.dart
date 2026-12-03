// 「我的」页固定头部（设置里的 pin 开关，2026-12-03 用户口径）。
//
// 开关打开后头部钉在页面顶部，只有下方内容滚动；默认仍走 SliverAppBar 的
// 折叠行为（往上滚时封面与资料收起）。两条都要钉住，否则默认值被改掉没人发现。

import 'package:dio/dio.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/profile/profile_page.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_fixed_header.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('固定头部：头部不动，只有内容滚动', (tester) async {
    await _pump(tester, pinHeader: true);

    final header = find.byType(ProfileFixedHeader);
    expect(header, findsOneWidget);
    expect(find.byType(SliverAppBar), findsNothing);

    final headerTop = tester.getTopLeft(header).dy;
    final item = find.text('编辑资料');
    final itemTop = tester.getTopLeft(item).dy;

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pump();

    expect(tester.getTopLeft(header).dy, headerTop, reason: '头部应钉在页面顶部，不随内容滚动');
    expect(
      tester.getTopLeft(item).dy,
      lessThan(itemTop),
      reason: '下方内容必须真的滚了，否则这条断言证明不了什么',
    );
  });

  testWidgets('默认不固定：头部是 SliverAppBar，随内容收起', (tester) async {
    await _pump(tester, pinHeader: false);

    expect(find.byType(SliverAppBar), findsOneWidget);
    expect(find.byType(ProfileFixedHeader), findsNothing);
  });

  testWidgets('页面开着时切换开关：两种布局来回切都不崩', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // 两种布局共用同一个 ScrollController，切换时会先后挂到两个 ScrollView 上；
    // 这里钉住"不会因此抛异常"（ScrollController.offset 在多个 position 时断言）。
    final prefs = await _pump(tester, pinHeader: false);
    expect(find.byType(SliverAppBar), findsOneWidget);

    await prefs.setPinHeader(true);
    await tester.pump();
    expect(find.byType(ProfileFixedHeader), findsOneWidget);
    expect(tester.takeException(), isNull);

    await prefs.setPinHeader(false);
    await tester.pump();
    expect(find.byType(SliverAppBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeAuthStore extends AuthStore {
  _FakeAuthStore(this._fakeProfile, AuthService auth, UserRepository users)
    : super(auth, users);

  final Profile _fakeProfile;

  @override
  Profile? get profile => _fakeProfile;
}

Future<ProfilePrefsStore> _pump(
  WidgetTester tester, {
  required bool pinHeader,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final client = SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_x',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  final users = UserRepository(client);
  final prefs = ProfilePrefsStore(pinHeader);

  const profile = Profile(
    userId: 'u1',
    name: '张三',
    phone: '13800138000',
    identity: 'student',
  );

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthStore>(
            create: (_) => _FakeAuthStore(profile, AuthService(client), users),
          ),
          Provider<UserRepository>.value(value: users),
          ChangeNotifierProvider<ProfilePrefsStore>.value(value: prefs),
          // 内容里的「版本更新」读它；本测试不触发检查，给个空 Store 即可。
          ChangeNotifierProvider<UpdateStore>(
            create: (_) => UpdateStore(AppUpdateRepository(Dio())),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const ProfilePage()),
      ),
    ),
  );
  // 学校列表那次请求在测试环境里失败并被页面吞掉，pump 一次让首帧出来即可。
  await tester.pump();
  return prefs;
}
