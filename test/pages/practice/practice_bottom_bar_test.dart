// 练习页底部操作区（2026-11-30 / 2026-12-01 用户口径）：
//   · 「检查」改名「作答」，不再独占一行，靠右；
//   · 收藏 / 报告 / 答题卡是左侧的图标按钮，评论在作答左边；
//   · 批量练习必须仍有答题卡入口——它是跳题的唯一方式。
//
// 为什么值得测：这些都是"版式"，错法（按钮又占一行、答题卡在窄屏彻底消失、
// 320 宽度溢出）不会在 analyze 里露头，只有真渲染一次才发现。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/practice/state/practice_runner.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_bottom_bar.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('收藏 / 报告 / 答题卡在左，评论在作答左边', (tester) async {
    await _pump(tester, onOpenAnswerSheet: () {});

    expect(find.text('检查'), findsNothing, reason: '按钮已改名「作答」');
    expect(find.byTooltip('收藏本题'), findsOneWidget);
    expect(find.byTooltip('报告'), findsOneWidget);
    expect(find.byTooltip(RegExp('答题卡')), findsOneWidget);
    expect(find.byTooltip('评论'), findsOneWidget);
    expect(find.byTooltip('作答'), findsOneWidget);

    final favorite = tester.getRect(find.byTooltip('收藏本题'));
    final report = tester.getRect(find.byTooltip('报告'));
    final sheet = tester.getRect(find.byTooltip(RegExp('答题卡')));
    final comment = tester.getRect(find.byTooltip('评论'));
    final answer = tester.getRect(find.widgetWithText(DuoButton, '作答'));

    expect(favorite.left, lessThan(report.left), reason: '报告在收藏右边');
    expect(report.left, lessThan(sheet.left));
    expect(sheet.left, lessThan(comment.left), reason: '评论在答题卡右边');
    expect(comment.left, lessThan(answer.left), reason: '评论在作答左边');
    // 390 宽、左右各 20 的页面边距：按钮右缘应落在最右侧
    expect(answer.right, greaterThan(390 - 64), reason: '主按钮贴着右边缘');
  });

  testWidgets('未作答时「作答」禁用，作答后启用（按钮不再显示键帽）', (tester) async {
    final runner = await _pump(tester);

    final button = find.widgetWithText(DuoButton, '作答');
    expect(tester.widget<DuoButton>(button).onPressed, isNull);

    runner.setDraft(const ChoiceAnswer(['A']));
    await tester.pump();

    expect(tester.widget<DuoButton>(button).onPressed, isNotNull);
    // 2026-12-01 用户口径：答题页按钮不显示快捷键提示
    expect(find.text('Enter'), findsNothing, reason: '按钮不再显示键帽');
  });

  testWidgets('点「作答」回调一次', (tester) async {
    var checks = 0;
    final runner = await _pump(tester, onCheck: () => checks++);

    runner.setDraft(const ChoiceAnswer(['A']));
    await tester.pump();
    await tester.tap(find.widgetWithText(DuoButton, '作答'));

    expect(checks, 1);
  });

  testWidgets('已判定：反馈条里同样有收藏 / 报告 / 评论 / 答题卡', (tester) async {
    await _pump(
      tester,
      snapshot: _gradedSnapshot,
      onOpenAnswerSheet: () {},
    );

    expect(find.text('答对了'), findsOneWidget);
    expect(find.byTooltip('收藏本题'), findsOneWidget);
    expect(find.byTooltip('报告'), findsOneWidget);
    expect(find.byTooltip('评论'), findsOneWidget);
    expect(find.byTooltip(RegExp('答题卡')), findsOneWidget);
    // 单题快照的末题按钮是「完成」（就是交卷）
    expect(find.text('完成'), findsOneWidget);
  });

  testWidgets('批量模式：答题卡入口在底部条上（翻页需要）', (tester) async {
    await _pump(
      tester,
      mode: PracticeMode.batch,
      onOpenAnswerSheet: () {},
      // 宽屏才显示键帽：390 宽时两颗按钮放不下图标 + 三字 + 键帽
      size: const Size(800, 800),
    );

    expect(find.text('上一题'), findsOneWidget);
    expect(find.byTooltip(RegExp('答题卡')), findsOneWidget);
    expect(find.byTooltip('上一题'), findsOneWidget);
    expect(find.byTooltip('下一题'), findsOneWidget);
    // 2026-12-01 用户口径：按钮不显示快捷键键帽（快捷键本身仍可用）
    expect(find.text('F4'), findsNothing);
    expect(find.text('F5'), findsNothing);
  });

  testWidgets('窄屏（320）不溢出', (tester) async {
    final runner = await _pump(tester, size: const Size(320, 700));

    runner.setDraft(const ChoiceAnswer(['A']));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Enter'), findsNothing, reason: '按钮不显示键帽');
  });

  testWidgets('批量模式在 320 也不溢出', (tester) async {
    await _pump(
      tester,
      mode: PracticeMode.batch,
      onOpenAnswerSheet: () {},
      size: const Size(320, 700),
    );

    expect(tester.takeException(), isNull);
  });
}

Future<PracticeRunner> _pump(
  WidgetTester tester, {
  PracticeMode mode = PracticeMode.instant,
  PracticeSessionSnapshot? snapshot,
  VoidCallback? onCheck,
  VoidCallback? onOpenAnswerSheet,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  // autoRefreshToken 必须关掉：它起的是周期定时器，flutter_test 会因为
  // 「widget 树销毁后仍有 pending timer」判失败。
  final client = SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_x',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  final runner = PracticeRunner(
    repository: PracticeRepository(client),
    snapshot: snapshot ?? _snapshot,
    mode: mode,
  );
  addTearDown(runner.dispose);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MultiProvider(
        providers: [
          ChangeNotifierProvider<FavoriteStore>.value(
            value: FavoriteStore(FavoriteRepository(client)),
          ),
          // 评论按钮会在 initState 拉一次计数；失败静默，不影响布局断言
          Provider<QuestionCommentRepository>.value(
            value: QuestionCommentRepository(client),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: runner,
              builder: (context, _) => Align(
                alignment: Alignment.bottomCenter,
                child: PracticeBottomBar(
                  runner: runner,
                  checking: false,
                  finishing: false,
                  onCheck: onCheck ?? () {},
                  onContinue: () {},
                  onFinish: () {},
                  onOpenAnswerSheet: onOpenAnswerSheet,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return runner;
}

final _snapshot = PracticeSessionSnapshot(
  sessionId: 's1',
  source: 'all',
  status: 'active',
  items: [
    for (var i = 0; i < 3; i++)
      PracticeItem(
        seq: i + 1,
        questionId: 'q$i',
        versionId: 'v$i',
        qtype: 'single_choice',
        content: QuestionContent(stem: [Block.text(text: '第 ${i + 1} 题')]),
      ),
  ],
);

/// 单题、已判定：用来渲染反馈条。
const _gradedSnapshot = PracticeSessionSnapshot(
  sessionId: 's1',
  source: 'all',
  status: 'active',
  items: [
    PracticeItem(
      seq: 1,
      questionId: 'q0',
      versionId: 'v0',
      qtype: 'single_choice',
      content: QuestionContent(stem: [Block.text(text: '第 1 题')]),
    ),
  ],
  answers: [
    PracticeAnswerRecord(
      questionId: 'q0',
      answer: {'type': 'choice', 'keys': ['A']},
      isCorrect: true,
    ),
  ],
);
