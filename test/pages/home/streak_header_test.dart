// 首页签到区的版式与口径。
//
// 钉住 2026-11-30 用户口径：
//   · 连续天数来自 CheckinStore 的签到月历（云端），不是看板的练习天数；
//   · 月历替换练习热力图，宽屏下与右侧统计并排且不溢出，
//     **大屏月历占 3/7、签到信息占 4/7**（同日晚些时候的第二轮要求）；
//   · 月历下方的「点箭头或左右滑动…」提示已删除；
//   · 统计文案是「今日学习」，不是旧的「今日已答」。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/pages/home/widgets/checkin_calendar.dart';
import 'package:mianyang_quiz/pages/home/widgets/streak_header.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('连续天数与今日学习来自签到月历', (tester) async {
    final store = CheckinStore(_FakeCheckinRepository());
    addTearDown(store.dispose);
    await store.loadMonth(DateTime.now());

    await _pump(tester, store, const Size(390, 844));

    expect(find.text('连续签到 9 天'), findsOneWidget);
    expect(find.text('今日目标'), findsOneWidget);
    expect(find.text('20 题'), findsOneWidget);
    expect(find.text('今日学习'), findsOneWidget);
    expect(find.text('3 题'), findsOneWidget);
    // 窄屏没有那块空白，不构建 910KB 的签到展览。
    expect(find.byKey(const ValueKey('checkin-showcase')), findsNothing);
    // 火苗：9 天 => 2 个（7–13 档）。
    expect(find.byKey(const ValueKey('streak-flame')), findsOneWidget);
    expect(find.byKey(const ValueKey('streak-flame-extra-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏 1280 下月历占 3/7、签到信息占 4/7，且不溢出', (tester) async {
    final store = CheckinStore(_FakeCheckinRepository());
    addTearDown(store.dispose);
    await store.loadMonth(DateTime.now());

    await _pump(tester, store, const Size(1280, 800));

    expect(find.text('连续签到 9 天'), findsOneWidget);

    // 用户 2026-11-30 第二轮口径：大屏下月历 3/7、签到信息 4/7。
    // 内容宽度 = 1280 − 左右各 pagePadding。
    const contentWidth = 1280.0 - AppMetrics.pagePadding * 2;
    final calendarWidth = tester.getSize(find.byType(CheckinMonthPager)).width;
    expect(calendarWidth, closeTo(contentWidth * 3 / 7, 0.5));

    // 提示文字已删除；翻月箭头仍在月份行里。
    expect(find.text('点箭头或左右滑动查看其他月份'), findsNothing);
    expect(find.byTooltip('上个月'), findsOneWidget);
    // 宽屏：签到展览在「累计签到 / 今日目标 / 今日学习」那排统计卡的正下方。
    expect(find.byKey(const ValueKey('checkin-showcase')), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('checkin-showcase'))).dy,
      greaterThan(tester.getBottomLeft(find.text('累计签到')).dy),
    );
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(WidgetTester tester, CheckinStore store, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => ChangeNotifierProvider<CheckinStore>.value(
        value: store,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(AppMetrics.pagePadding),
                child: StreakHeader(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  // 首帧之后 CheckinShowcase 才挂上 Lottie（性能优化：不抢首帧），
  // 所以需要再 pump 一次让延后的那一帧落地。
  await tester.pump();
  await tester.pump();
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
  Future<CheckinCalendar> fetchCalendar(DateTime month) async {
    String two(int n) => n.toString().padLeft(2, '0');
    final monthKey = '${month.year}-${two(month.month)}';
    final today = '$monthKey-${two(month.day)}';
    return CheckinCalendar(
      month: monthKey,
      today: today,
      todayChecked: true,
      checkedDays: {today},
      streakDays: 9,
      totalDays: 12,
      dailyGoal: 20,
      todayAnswers: 3,
    );
  }
}
