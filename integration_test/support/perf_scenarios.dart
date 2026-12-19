// 性能基线的新增场景（2026-12）：练习/考试舞台、100 题答题卡、
// 「我的」页头部折叠、首页大动画首次加载、启动装配。
//
// 全部走离线夹具（见 perf_harness.dart），不发真实网络；采集方式与
// performance_test.dart 一致：flutter drive --profile + watchPerformance。

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/app.dart';
import 'package:mianyang_quiz/bootstrap.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/home/widgets/checkin_showcase.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_backdrop.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/answer_sheet_data.dart';
import 'package:mianyang_quiz/widgets/answer_sheet_grid.dart';

import 'perf_harness.dart';

void registerExtraPerformanceTests(
  IntegrationTestWidgetsFlutterBinding binding,
) {
  testWidgets('帧耗时：练习舞台切题与作答（100 题）', (tester) async {
    final runner = buildPracticeRunner(itemCount: 100);
    addTearDown(runner.dispose);

    await tester.pumpWidget(perfScreen(practiceStageApp(runner)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await binding.watchPerformance(() async {
      for (var i = 0; i < 5; i++) {
        runner.jumpTo(i + 1);
        await tester.pump();
        await tester.pumpAndSettle();
        await tester.tap(find.text('B 选项 ${i + 2}'));
        await tester.pump();
        await tester.pumpAndSettle();
      }
    }, reportKey: 'practice_interaction');

    // 让 800ms 的草稿节流窗口走完，避免收尾时有未触发的定时器。
    await tester.pump(const Duration(milliseconds: 900));
  });

  testWidgets('帧耗时：考试舞台切题与作答（100 题）', (tester) async {
    final now = DateTime(2026, 9, 17, 10);
    final runner = buildExamRunner(now, itemCount: 100);
    addTearDown(runner.dispose);

    await tester.pumpWidget(perfScreen(examStageApp(runner, now)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await binding.watchPerformance(() async {
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('B 选项 ${i + 1}'));
        await tester.pump();
        await tester.pumpAndSettle();
        runner.advance();
        await tester.pump();
        await tester.pumpAndSettle();
      }
    }, reportKey: 'exam_interaction');

    await tester.pump(const Duration(milliseconds: 900));
  });

  testWidgets('帧耗时：100 题答题卡首次构建', (tester) async {
    final groups = groupCellsByType(
      List<String>.filled(100, 'single_choice'),
      (i) =>
          AnswerSheetCellState.values[i % AnswerSheetCellState.values.length],
    );

    await binding.watchPerformance(() async {
      await tester.pumpWidget(
        perfScreen(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 390,
              height: 600,
              child: AnswerSheetGrid(
                groups: groups,
                onJump: (_) {},
                typeLabel: (_) => '单项选择题',
                summary: '已作答 0/100',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }, reportKey: 'answer_sheet_100');
  });

  testWidgets('帧耗时：100 题答题卡重建（作答一次）', (tester) async {
    final content = ValueNotifier<Widget>(const SizedBox.shrink());
    addTearDown(content.dispose);

    Widget grid(String summary) => SizedBox(
      width: 390,
      height: 600,
      child: AnswerSheetGrid(
        groups: groupCellsByType(
          List<String>.filled(100, 'single_choice'),
          (i) =>
              AnswerSheetCellState.values[i %
                  AnswerSheetCellState.values.length],
        ),
        onJump: (_) {},
        typeLabel: (_) => '单项选择题',
        summary: summary,
      ),
    );

    // 先把主题热起来，测量窗口里只包含答题卡的重建。
    await tester.pumpWidget(
      perfScreen(
        Align(
          alignment: Alignment.topLeft,
          child: ValueListenableBuilder<Widget>(
            valueListenable: content,
            builder: (context, child, _) => child,
          ),
        ),
      ),
    );
    content.value = grid('已作答 0/100');
    await tester.pump();
    await tester.pump();

    await binding.watchPerformance(() async {
      for (var i = 1; i <= 5; i++) {
        content.value = grid('已作答 $i/100');
        await tester.pump();
      }
    }, reportKey: 'answer_sheet_100_rebuild');
  });

  testWidgets('帧耗时：「我的」页头部折叠', (tester) async {
    final opacity = ValueNotifier<double>(1);
    addTearDown(opacity.dispose);
    const profile = Profile(
      userId: 'perf-u1',
      name: '测试同学',
      phone: '13800138000',
      identity: 'student',
    );

    await tester.pumpWidget(
      perfScreen(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 390,
            height: 260,
            child: ValueListenableBuilder<double>(
              valueListenable: opacity,
              builder: (context, value, _) => ProfileBackdrop(
                profile: profile,
                schoolName: '绵阳市某中等职业学校',
                localBackgroundPath: null,
                opacity: value,
                pagePadding: 20,
              ),
            ),
          ),
        ),
      ),
    );
    // 先把默认封面（主题渐变 + 熊猫 SVG）预热好，测量窗口里只量折叠本身。
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }

    await binding.watchPerformance(() async {
      for (var i = 1; i <= 40; i++) {
        opacity.value = 1 - i / 40;
        await tester.pump(const Duration(milliseconds: 16));
      }
    }, reportKey: 'profile_collapse');
  });

  testWidgets('帧耗时：宽屏首页签到动画首次加载', (tester) async {
    final show = ValueNotifier<bool>(false);
    addTearDown(show.dispose);

    await tester.pumpWidget(
      perfScreen(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 500,
            height: 300,
            child: ValueListenableBuilder<bool>(
              valueListenable: show,
              builder: (context, visible, _) =>
                  visible ? const CheckinShowcase() : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await binding.watchPerformance(() async {
      show.value = true;
      await tester.pump();
    }, reportKey: 'showcase_first_frame');

    await binding.watchPerformance(() async {
      for (var i = 0; i < 40; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 16));
      }
    }, reportKey: 'showcase_settle');

    show.value = false;
    await tester.pump();
  });

  testWidgets('启动：bootstrap 到首帧', (tester) async {
    if (!Env.isConfigured) {
      markTestSkipped('未提供配置（--dart-define-from-file=config/dev.json）');
      return;
    }
    final sw = Stopwatch()..start();
    final startup = await bootstrap();
    final bootstrapMs = sw.elapsedMicroseconds / 1000;
    await tester.pumpWidget(MianyangQuizApp(startup: startup));
    await tester.pump();
    final firstFrameMs = sw.elapsedMicroseconds / 1000 - bootstrapMs;
    final totalMs = sw.elapsedMicroseconds / 1000;
    sw.stop();

    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['startup'] = <String, dynamic>{
      'bootstrap_ms': bootstrapMs,
      'first_frame_ms': firstFrameMs,
      'total_ms': totalMs,
    };

    // 把根组件卸掉，让它按 dispose 收尾（与 app_boot_test.dart 同一条约定：
    // 依赖由 MianyangQuizApp 自己释放，不在这里再 dispose 一次）。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
