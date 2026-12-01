// 连续签到火苗：档位、灰度、固定外框尺寸（2026-12-01）。
//
// 钉住用户口径：
//   · 0 天仍然画 1 个火苗（灰、暂停），不是把火苗整个拿掉；
//   · 1–6 天 1 个、7–13 天 2 个、≥14 天 3 个；
//   · 额外火苗用 Transform/Positioned 叠在固定盒子里，外框尺寸不随天数变化。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/home/widgets/streak_flame.dart';

void main() {
  test('火苗个数档位', () {
    expect(StreakFlame.flameCountFor(0), 1);
    expect(StreakFlame.flameCountFor(1), 1);
    expect(StreakFlame.flameCountFor(6), 1);
    expect(StreakFlame.flameCountFor(7), 2);
    expect(StreakFlame.flameCountFor(13), 2);
    expect(StreakFlame.flameCountFor(14), 3);
    expect(StreakFlame.flameCountFor(99), 3);
  });

  testWidgets('0 天：灰色、暂停，外框固定', (tester) async {
    await _pump(tester, 0);

    final main = tester.widget<AppLottie>(
      find.byKey(const ValueKey('streak-flame-main')),
    );
    expect(main.grayscale, isTrue);
    expect(main.animate, isFalse);
    expect(main.opacity, lessThan(1));
    expect(find.byKey(const ValueKey('streak-flame-extra-1')), findsNothing);
    expect(find.byKey(const ValueKey('streak-flame-extra-2')), findsNothing);
    expect(
      tester.getSize(find.byKey(const ValueKey('streak-flame'))),
      const Size(56, 48),
    );
  });

  testWidgets('1–6 天：一个彩色火苗，开始播放', (tester) async {
    await _pump(tester, 3);

    final main = tester.widget<AppLottie>(
      find.byKey(const ValueKey('streak-flame-main')),
    );
    expect(main.grayscale, isFalse);
    expect(main.animate, isTrue);
    expect(find.byKey(const ValueKey('streak-flame-extra-1')), findsNothing);
  });

  testWidgets('7–13 天：两个火苗，外框尺寸不变', (tester) async {
    await _pump(tester, 10);

    expect(find.byKey(const ValueKey('streak-flame-extra-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('streak-flame-extra-2')), findsNothing);
    expect(
      tester.getSize(find.byKey(const ValueKey('streak-flame'))),
      const Size(56, 48),
    );
  });

  testWidgets('≥14 天：三个火苗，外框尺寸不变', (tester) async {
    await _pump(tester, 20);

    expect(find.byKey(const ValueKey('streak-flame-extra-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('streak-flame-extra-2')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('streak-flame'))),
      const Size(56, 48),
    );
  });
}

Future<void> _pump(WidgetTester tester, int streak) async {
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(child: StreakFlame(streak: streak)),
        ),
      ),
    ),
  );
  await tester.pump();
}
