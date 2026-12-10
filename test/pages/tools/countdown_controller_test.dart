// 倒计时控制器：用注入的假时钟 + tester.pump 推进 Timer.periodic。
// 不依赖真实等待，也不引入 fake_async（它只是 flutter_test 的传递依赖）。

import 'package:flutter_test/flutter_test.dart';
import 'package:mianyang_quiz/pages/tools/state/countdown_controller.dart';

void main() {
  late DateTime now;
  late int alarms;
  late CountdownController controller;

  setUp(() {
    now = DateTime(2026, 12, 10, 8);
    alarms = 0;
    controller = CountdownController(
      clock: () => now,
      onFinished: () => alarms++,
      initial: const Duration(minutes: 5),
    );
    addTearDown(controller.dispose);
  });

  /// 先推假时钟，再让 FakeAsync 跑过同样长的时间，触发周期定时器。
  Future<void> elapse(WidgetTester tester, Duration duration) async {
    now = now.add(duration);
    await tester.pump(duration);
  }

  testWidgets('开始后按截止时刻递减，显示从整段时长起步', (tester) async {
    expect(controller.displayRemaining, const Duration(minutes: 5));
    controller.start();
    expect(controller.status, CountdownStatus.running);

    // 不到 1 秒仍显示 05:00（ceil），不会先闪 04:59。
    await elapse(tester, const Duration(milliseconds: 250));
    expect(controller.displayRemaining, const Duration(minutes: 5));

    await elapse(tester, const Duration(seconds: 1));
    expect(
      controller.displayRemaining,
      const Duration(minutes: 4, seconds: 59),
    );
    expect(controller.isRunning, isTrue);

    // 测试结束前必须停掉周期定时器：flutter_test 的 pending-timer 检查
    // 发生在 addTearDown 之前，靠 tearDown 里的 dispose 来不及。
    controller.reset();
  });

  testWidgets('暂停冻结剩余时间，继续后不补扣暂停期间的墙钟', (tester) async {
    controller.start();
    await elapse(tester, const Duration(seconds: 10));
    controller.pause();
    final frozen = controller.remaining;
    expect(controller.status, CountdownStatus.paused);
    expect(frozen.inSeconds, closeTo(290, 1));

    // 暂停后定时器已取消：墙钟再走 1 分钟，剩余不变。
    now = now.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));
    expect(controller.remaining, frozen);

    controller.start();
    await elapse(tester, const Duration(seconds: 5));
    expect(controller.remaining.inSeconds, closeTo(frozen.inSeconds - 5, 1));

    controller.reset();
  });

  testWidgets('到点转 finished 并只提醒一次，restart 可再来一轮', (tester) async {
    controller.select(const Duration(seconds: 5));
    controller.start();
    await elapse(tester, const Duration(seconds: 5));

    expect(controller.status, CountdownStatus.finished);
    expect(controller.displayRemaining, Duration.zero);
    expect(alarms, 1);

    // 多余的 tick / refresh / pause 都不该再响。
    await elapse(tester, const Duration(seconds: 2));
    controller.refresh();
    controller.pause();
    expect(alarms, 1);
    expect(controller.status, CountdownStatus.finished);

    controller.restart();
    expect(controller.status, CountdownStatus.running);
    await elapse(tester, const Duration(seconds: 5));
    expect(alarms, 2);
  });

  testWidgets('暂停瞬间恰好到点：转 finished 而不是冻结成 paused', (tester) async {
    controller.select(const Duration(seconds: 3));
    controller.start();
    // 只推假时钟、不跑定时器，然后直接暂停——模拟 tick 还没来得及执行。
    now = now.add(const Duration(seconds: 3));
    controller.pause();

    expect(controller.status, CountdownStatus.finished);
    expect(alarms, 1);
  });

  testWidgets('重置回到所选时长，运行中不能改时长', (tester) async {
    controller.select(const Duration(minutes: 10));
    expect(controller.total, const Duration(minutes: 10));

    controller.start();
    expect(controller.select(const Duration(minutes: 1)), isFalse);
    expect(controller.total, const Duration(minutes: 10));

    controller.reset();
    expect(controller.status, CountdownStatus.idle);
    expect(controller.remaining, const Duration(minutes: 10));

    controller.select(const Duration(minutes: 1));
    expect(controller.displayRemaining, const Duration(minutes: 1));
  });

  testWidgets('最后 10 秒标记（含边界），且只在运行时成立', (tester) async {
    controller.select(const Duration(seconds: 12));
    controller.start();
    await elapse(tester, const Duration(seconds: 2));
    expect(controller.displayRemaining, const Duration(seconds: 10));
    expect(controller.isLow, isTrue);

    controller.pause();
    expect(controller.isLow, isFalse);
  });

  testWidgets('自定义时长夹到 1 秒 ~ 99:59', (tester) async {
    controller.select(Duration.zero);
    expect(controller.total, CountdownController.minDuration);

    controller.select(const Duration(hours: 5));
    expect(controller.total, CountdownController.maxDuration);
  });
}
