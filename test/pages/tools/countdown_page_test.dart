// 倒计时页：用注入的假时钟与回调驱动，不碰真实音频/唤醒锁插件。
//
// 注意：运行期间绝不能用 pumpAndSettle（Timer.periodic 一直在排期），
// 一律用显式 pump(Duration)。结束后定时器已取消，才可以用 settle。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/tools/countdown_page.dart';
import 'package:mianyang_quiz/pages/tools/widgets/countdown_immersive.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

void main() {
  testWidgets('选 1 分钟跑完：提醒只响一次，常亮随运行开关', (tester) async {
    var now = DateTime(2026, 12, 10, 8);
    var alarms = 0;
    final wake = <bool>[];
    await _pump(
      tester,
      clock: () => now,
      onAlarm: () async => alarms++,
      onWakeLock: (value) async => wake.add(value),
    );

    expect(find.text('05:00'), findsOneWidget);
    expect(find.text('准备开始'), findsOneWidget);

    await tester.tap(find.text('1 分钟'));
    await tester.pump();
    expect(find.text('01:00'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('countdown-primary')));
    await tester.pump();
    expect(find.text('进行中'), findsOneWidget);
    expect(wake.last, isTrue);

    now = now.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));

    expect(alarms, 1);
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text('时间到'), findsOneWidget);
    expect(wake.last, isFalse);
  });

  testWidgets('暂停冻结、继续不补扣墙钟、重置回所选时长', (tester) async {
    var now = DateTime(2026, 12, 10, 8);
    await _pump(
      tester,
      clock: () => now,
      onAlarm: () async {},
      onWakeLock: (_) async {},
    );

    await tester.tap(find.text('1 分钟'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('countdown-primary')));
    await tester.pump();

    now = now.add(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('00:50'), findsOneWidget);

    // 第二下不走真实点击：DuoButton 的 TapGate 用真实墙钟冷却 350ms，
    // 测试里连续 tap 会被吞掉。直接调回调，生产代码的防连点不动。
    await _pressPrimary(tester);
    await tester.pump();
    expect(find.text('已暂停'), findsOneWidget);

    // 暂停后定时器已取消：墙钟走 1 分钟，剩余不变。
    now = now.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('00:50'), findsOneWidget);

    await _pressPrimary(tester);
    await tester.pump();
    expect(find.text('进行中'), findsOneWidget);

    await _pressReset(tester);
    await tester.pump();
    expect(find.text('01:00'), findsOneWidget);
    expect(find.text('准备开始'), findsOneWidget);
  });

  testWidgets('自定义时长：分/秒输入后回到表盘', (tester) async {
    await _pump(
      tester,
      clock: () => DateTime(2026, 12, 10, 8),
      onAlarm: () async {},
      onWakeLock: (_) async {},
    );

    // 点 chip 本体而不是里面的 Text：Text 在 chip 的 ink 层下面，
    // 直接点文字会触发「offset 不命中」的测试警告。
    await tester.tap(find.byType(ActionChip));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('countdown-custom-minutes')),
      '2',
    );
    await tester.enterText(
      find.byKey(const ValueKey('countdown-custom-seconds')),
      '30',
    );
    await tester.pump();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();

    expect(find.text('02:30'), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(844, 390), Size(1280, 800)]) {
    testWidgets('布局 ${size.width.toInt()}x${size.height.toInt()} 不溢出', (
      tester,
    ) async {
      await _pump(
        tester,
        size: size,
        clock: () => DateTime(2026, 12, 10, 8),
        onAlarm: () async {},
        onWakeLock: (_) async {},
      );

      expect(find.text('05:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('全屏投影：进入后也常亮，退出恢复 AppBar', (tester) async {
    final wake = <bool>[];
    await _pump(
      tester,
      clock: () => DateTime(2026, 12, 10, 8),
      onAlarm: () async {},
      onWakeLock: (value) async => wake.add(value),
    );

    await tester.tap(find.byTooltip('全屏投影'));
    await tester.pumpAndSettle();
    expect(find.byType(CountdownImmersive), findsOneWidget);
    expect(find.text('倒计时'), findsNothing);
    expect(wake.last, isTrue);

    await tester.tap(find.byTooltip('退出全屏'));
    await tester.pumpAndSettle();
    expect(find.byType(CountdownImmersive), findsNothing);
    expect(find.text('倒计时'), findsOneWidget);
    expect(wake.last, isFalse);
  });

  testWidgets('全屏投影：计时数字与按钮状态跟着控制器刷新', (tester) async {
    var now = DateTime(2026, 12, 10, 8);
    await _pump(
      tester,
      clock: () => now,
      onAlarm: () async {},
      onWakeLock: (_) async {},
    );

    await tester.tap(find.byTooltip('全屏投影'));
    await tester.pumpAndSettle();
    expect(find.text('05:00'), findsOneWidget);

    // 全屏形态必须订阅控制器：开始时图标变暂停，之后数字随整秒推进。
    await tester.tap(find.byTooltip('开始/继续'));
    await tester.pump();
    expect(find.byTooltip('暂停'), findsOneWidget);

    now = now.add(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('04:55'), findsOneWidget);
    expect(find.text('进行中'), findsOneWidget);

    // 暂停收尾：避免测试结束时还挂着 Timer.periodic。
    await tester.tap(find.byTooltip('暂停'));
    await tester.pump();
    expect(find.text('已暂停'), findsOneWidget);
  });
}

Future<void> _pressPrimary(WidgetTester tester) async {
  final button = tester.widget<DuoButton>(
    find.byKey(const ValueKey('countdown-primary')),
  );
  button.onPressed!.call();
}

Future<void> _pressReset(WidgetTester tester) async {
  final button = tester.widget<DuoButton>(
    find.byKey(const ValueKey('countdown-reset')),
  );
  button.onPressed!.call();
}

Future<void> _pump(
  WidgetTester tester, {
  required DateTime Function() clock,
  required Future<void> Function() onAlarm,
  required Future<void> Function(bool keepAwake) onWakeLock,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: CountdownPage(
          clock: clock,
          onAlarm: onAlarm,
          onWakeLock: onWakeLock,
        ),
      ),
    ),
  );
  await tester.pump();
}
