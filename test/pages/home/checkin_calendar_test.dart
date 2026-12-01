// 签到月历的两条口径（2026-11-30 用户要求）：
//   · 签到日不再用小圆点，而是**圆圈包住数字**；今天用浅灰圆、签到用主色圆；
//   · 月份行有上下箭头，Windows 上不依赖左右滑动也能翻月。
//
// 为什么值得测：这两条都是纯视觉约定，写错了 analyze 不会报——只有渲染出来
// 核对颜色与形状才看得出来。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/pages/home/widgets/checkin_calendar.dart';
import 'package:mianyang_quiz/pages/home/widgets/checkin_month_grid.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('签到日与今天都画成圆圈：签到用主色、今天用浅灰', (tester) async {
    await _pumpGrid(
      tester,
      calendar: const CheckinCalendar(
        month: '2026-11',
        today: '2026-11-10',
        todayChecked: false,
        checkedDays: {'2026-11-05'},
        streakDays: 1,
        totalDays: 1,
        dailyGoal: 20,
        todayAnswers: 3,
      ),
    );

    final scheme = Theme.of(
      tester.element(find.byType(CheckinMonthGrid)),
    ).colorScheme;

    final checked = _decorationOf(tester, '2026-11-05')!;
    expect(checked.color, scheme.primary, reason: '签到日要用主色圆');
    expect(checked.shape, BoxShape.circle);

    final today = _decorationOf(tester, '2026-11-10')!;
    expect(today.color, scheme.surfaceContainerHighest, reason: '今天要用浅灰圆');
    expect(today.shape, BoxShape.circle);

    final normal = _decorationOf(tester, '2026-11-06');
    expect(normal?.color, isNull, reason: '普通日期不画底');
  });

  testWidgets('月份行的上下箭头能翻月', (tester) async {
    final store = CheckinStore(_FakeCheckinRepository());
    addTearDown(store.dispose);

    tester.view.physicalSize = const Size(390, 844);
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
              body: Padding(
                padding: EdgeInsets.all(AppMetrics.pagePadding),
                child: CheckinMonthPager(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final now = DateTime.now();
    expect(find.text('${now.year}年${now.month}月'), findsOneWidget);

    await tester.tap(find.byTooltip('上个月'));
    await tester.pumpAndSettle();

    final prev = DateTime(now.year, now.month - 1, 1);
    expect(find.text('${prev.year}年${prev.month}月'), findsOneWidget);
    expect(store.error, isNull);
  });
}

Future<void> _pumpGrid(
  WidgetTester tester, {
  required CheckinCalendar calendar,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: CheckinMonthGrid(
            month: DateTime(2026, 11),
            calendar: calendar,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// 某一天的日期格子（Container 带 `checkin-day-<date>` key）。
BoxDecoration? _decorationOf(WidgetTester tester, String dateKey) {
  final container = tester.widget<Container>(
    find.byKey(ValueKey('checkin-day-$dateKey')),
  );
  return container.decoration as BoxDecoration?;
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
    final key = '${month.year}-${two(month.month)}';
    return CheckinCalendar(
      month: key,
      today: '$key-${two(month.day)}',
      todayChecked: false,
      checkedDays: const {},
      streakDays: 0,
      totalDays: 0,
      dailyGoal: 20,
      todayAnswers: 0,
    );
  }
}
