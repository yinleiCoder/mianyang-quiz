// 设置页：三组内容都在，打乱选项默认关、点一下能改并持久化。
//
// 这些偏好原先散在组卷页/练习页顶栏/我的页；搬到设置页后，至少要有一次
// "开关真的绑定到 Store"的回归。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/settings/settings_page.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('三组都在，打乱选项默认关且可切换', (tester) async {
    // ListView 只构建可见项：屏幕矮了「学习计划」组不会被建出来，find 自然找不到。
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = PracticePrefsStore();
    final bankPrefs = BankPrefsStore();
    final profilePrefs = ProfilePrefsStore();
    final sound = SfxService();
    final checkin = CheckinStore(_FakeCheckinRepository());

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, _) => MultiProvider(
          providers: [
            ChangeNotifierProvider<PracticePrefsStore>.value(value: prefs),
            ChangeNotifierProvider<BankPrefsStore>.value(value: bankPrefs),
            ChangeNotifierProvider<ProfilePrefsStore>.value(
              value: profilePrefs,
            ),
            ChangeNotifierProvider<SfxService>.value(value: sound),
            ChangeNotifierProvider<CheckinStore>.value(value: checkin),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SettingsPage(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('外观'), findsOneWidget);
    expect(find.text('键盘快捷键'), findsOneWidget);
    expect(find.text('练习偏好'), findsOneWidget);
    expect(find.text('学习计划'), findsOneWidget);
    expect(find.text('打乱选项顺序'), findsOneWidget);
    expect(find.text('练题音效'), findsOneWidget);
    expect(find.text('答对后自动跳转'), findsOneWidget);
    expect(find.text('今日目标题数'), findsOneWidget);
    expect(find.text('学习提醒'), findsOneWidget);
    expect(find.text('登录设备管理'), findsOneWidget);
    expect(find.text('题库分页数'), findsOneWidget);
    expect(find.text('题库列表每页 10 道题 · 点击调整'), findsOneWidget);
    // 「我的」页固定头部：默认关，点一下写进本机偏好
    expect(find.text('「我的」页固定头部'), findsOneWidget);
    final pinTile = find.widgetWithText(SwitchListTile, '「我的」页固定头部');
    expect(tester.widget<SwitchListTile>(pinTile).value, isFalse);
    await tester.tap(pinTile);
    await tester.pump();
    expect(profilePrefs.pinHeader, isTrue);

    final shuffle = find.widgetWithText(SwitchListTile, '打乱选项顺序');
    expect(tester.widget<SwitchListTile>(shuffle).value, isFalse);

    await tester.tap(shuffle);
    await tester.pump();
    expect(prefs.shuffleOptions, isTrue);

    // 题库分页数：加减 1 与手输任意值都要落到 Store，副标题随之更新
    await tester.tap(find.text('题库分页数'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(bankPrefs.pageSize, 11);
    expect(find.text('题库列表每页 11 道题 · 点击调整'), findsOneWidget);

    // 不是预设档位：23 也要能直接输入
    await tester.enterText(find.byType(TextField), '23');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(bankPrefs.pageSize, 23);
    expect(find.text('题库列表每页 23 道题 · 点击调整'), findsOneWidget);
  });
}

class _FakeCheckinRepository extends CheckinRepository {
  _FakeCheckinRepository()
    : super(
        SupabaseClient(
          'https://example.supabase.co',
          'sb_publishable_x',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  @override
  Future<CheckinCalendar> fetchCalendar(DateTime month) async =>
      const CheckinCalendar(
        month: '2026-11',
        today: '2026-11-30',
        todayChecked: false,
        checkedDays: {},
        streakDays: 0,
        totalDays: 0,
        dailyGoal: 20,
        todayAnswers: 0,
      );
}
