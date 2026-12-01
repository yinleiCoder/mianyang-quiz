// 练习页快捷键的装配：
//   · F5/F4 翻题，首末题边界不动；
//   · Enter 只在可作答时提交一次；判定之后同一个键变成「继续」；
//   · 答错后 Enter 也要能继续（用户 2026-12-01 明确要求）；
//   · 批量模式 Enter 不单题提交；
//   · 填空输入框里 Enter 走 IME（不提交），done 才提交；
//   · 宽屏答题卡点第 6 题只写目标 index，不扫中间题号（闪动回归）。

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/pages/practice/state/practice_runner.dart';
import 'package:mianyang_quiz/pages/practice/widgets/answer_sheet.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_stage.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('F5/F4 翻题，首末题不动', (tester) async {
    final repo = _FakePracticeRepository();
    final runner = _runner(repo, itemCount: 3);
    addTearDown(runner.dispose);
    await _pumpStage(tester, runner);

    await _press(tester, LogicalKeyboardKey.f5);
    await _settlePage(tester);
    expect(runner.index, 1);

    await _press(tester, LogicalKeyboardKey.f5);
    await _settlePage(tester);
    expect(runner.index, 2);

    await _press(tester, LogicalKeyboardKey.f5);
    await _settlePage(tester);
    expect(runner.index, 2, reason: '末题 F5 不映射成交卷');

    await _press(tester, LogicalKeyboardKey.f4);
    await _settlePage(tester);
    expect(runner.index, 1);

    await _press(tester, LogicalKeyboardKey.f4);
    await _settlePage(tester);
    expect(runner.index, 0);

    await _press(tester, LogicalKeyboardKey.f4);
    await _settlePage(tester);
    expect(runner.index, 0, reason: '首题 F4 不动');
  });

  testWidgets('Enter：可作答时提交一次，判定后变「继续」', (tester) async {
    final repo = _FakePracticeRepository();
    final runner = _runner(repo, itemCount: 2);
    addTearDown(runner.dispose);
    await _pumpStage(tester, runner);

    await _press(tester, LogicalKeyboardKey.enter);
    expect(repo.submitCalls, 0, reason: '未作答时 Enter 不提交');

    runner.setDraft(const ChoiceAnswer(['A']));
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();
    expect(repo.submitCalls, 1);
    expect(runner.index, 0, reason: '提交只判当前题，不跳题');

    await _press(tester, LogicalKeyboardKey.enter);
    await tester.pump();
    expect(repo.submitCalls, 1, reason: '已判定后 Enter 不再提交');
    expect(runner.index, 1, reason: '已判定后 Enter 等同反馈条的「继续」');
  });

  testWidgets('答错后 Enter 继续到下一题', (tester) async {
    final repo = _FakePracticeRepository(correct: false);
    final runner = _runner(repo, itemCount: 2);
    addTearDown(runner.dispose);
    await _pumpStage(tester, runner);

    // 选 B，卷面答案是 A：即时模式立刻判错
    runner.setDraft(const ChoiceAnswer(['B']));
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.enter);
    await tester.pump();
    await tester.pump();

    expect(runner.runtimeAt(0).verdict, isFalse, reason: '先确认这一题真的是错的');
    expect(runner.index, 0, reason: '答错停在原地等学生看解析');

    await _press(tester, LogicalKeyboardKey.enter);
    await tester.pump();
    expect(runner.index, 1, reason: '答错后 Enter 应等同「继续」');
  });

  testWidgets('批量模式 Enter 不单题提交', (tester) async {
    final repo = _FakePracticeRepository();
    final runner = _runner(repo, itemCount: 2, mode: PracticeMode.batch);
    addTearDown(runner.dispose);
    await _pumpStage(tester, runner);

    runner.setDraft(const ChoiceAnswer(['A']));
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.enter);
    await tester.pump();

    expect(repo.submitCalls, 0);
  });

  testWidgets('填空：输入框里的 Enter 不提交，IME done 才提交', (tester) async {
    final repo = _FakePracticeRepository();
    final runner = _runner(repo, itemCount: 1, fillBlank: true);
    addTearDown(runner.dispose);
    await _pumpStage(tester, runner);

    await tester.enterText(find.byType(TextField), '北京');
    await tester.pump();

    await _press(tester, LogicalKeyboardKey.enter);
    expect(repo.submitCalls, 0, reason: 'Enter 应还给输入法');

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump();

    expect(repo.submitCalls, 1);
  });

  testWidgets('填空：判定后输入框里的 Enter 变成「继续」', (tester) async {
    final repo = _FakePracticeRepository(correct: false);
    final runner = _runner(repo, itemCount: 2, fillBlank: true);
    addTearDown(runner.dispose);
    await _pumpStage(tester, runner);

    await tester.enterText(find.byType(TextField), '上海');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump();

    expect(repo.submitCalls, 1);
    expect(runner.runtimeAt(0).verdict, isFalse);
    // 焦点仍在输入框上：readOnly 之后不能再吞 Enter，否则"答错按 Enter 没反应"
    await _press(tester, LogicalKeyboardKey.enter);
    await tester.pump();
    expect(runner.index, 1, reason: '判定后 Enter 应等同「继续」');
  });

  testWidgets('宽屏答题卡点第 6 题：只写目标 index，不扫中间题', (tester) async {
    final repo = _FakePracticeRepository();
    final runner = _runner(repo, itemCount: 6);
    addTearDown(runner.dispose);
    await _pumpStage(tester, runner, size: const Size(1280, 800));

    final seen = <int>[];
    runner.addListener(() => seen.add(runner.index));

    await tester.tap(
      find.descendant(of: find.byType(AnswerSheet), matching: find.text('6')),
    );
    await tester.pump();

    expect(seen, [5], reason: '点答题卡只应通知一次目标题');

    // 第一帧结束才启动 animateToPage；再走一帧动画才真正完成。
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(seen, [5], reason: '翻页动画期间不能再写回中间题');
    expect(_pageOf(tester), 5);
  });
}

PracticeRunner _runner(
  _FakePracticeRepository repo, {
  required int itemCount,
  PracticeMode mode = PracticeMode.instant,
  bool fillBlank = false,
}) => PracticeRunner(
  repository: repo,
  snapshot: _snapshot(itemCount: itemCount, fillBlank: fillBlank),
  mode: mode,
);

PracticeSessionSnapshot _snapshot({
  required int itemCount,
  required bool fillBlank,
}) {
  return PracticeSessionSnapshot(
    sessionId: 's1',
    source: 'all',
    status: 'active',
    totalCount: itemCount,
    items: [
      for (var i = 1; i <= itemCount; i++)
        if (fillBlank && i == 1)
          const PracticeItem(
            seq: 1,
            questionId: 'q1',
            versionId: 'v1',
            qtype: 'fill_blank',
            content: QuestionContent(
              stem: [Block.text(text: '中国的首都是____。')],
              answer: BlankServerAnswer(values: ['北京']),
            ),
          )
        else
          PracticeItem(
            seq: i,
            questionId: 'q$i',
            versionId: 'v$i',
            qtype: 'single_choice',
            content: QuestionContent(
              stem: [Block.text(text: '第 $i 题')],
              options: const [
                QuestionOption(
                  key: 'A',
                  label: [Block.text(text: '甲')],
                ),
              ],
              answer: const ServerAnswer.choice(keys: ['A']),
            ),
          ),
    ],
  );
}

Future<void> _pumpStage(
  WidgetTester tester,
  PracticeRunner runner, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final client = SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_x',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MultiProvider(
        providers: [
          ChangeNotifierProvider<SfxService>.value(value: SfxService()),
          // 关掉"答对 1 秒自动跳"，测试里的 index 才只由快捷键/答题卡驱动。
          ChangeNotifierProvider<PracticePrefsStore>.value(
            value: PracticePrefsStore(false),
          ),
          // 底部条的收藏按钮
          ChangeNotifierProvider<FavoriteStore>.value(
            value: FavoriteStore(FavoriteRepository(client)),
          ),
          // 评论按钮会拉一次计数（失败静默）
          Provider<QuestionCommentRepository>.value(
            value: QuestionCommentRepository(client),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SafeArea(child: PracticeStage(runner: runner)),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(); // FocusScope.autofocus 生效
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
}

Future<void> _settlePage(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
}

int _pageOf(WidgetTester tester) =>
    tester.widget<PageView>(find.byType(PageView)).controller!.page!.round();

class _FakePracticeRepository extends PracticeRepository {
  _FakePracticeRepository({this.correct = true}) : super(_client);

  // autoRefreshToken 必须关掉：周期定时器会让 flutter_test 判「还有 pending timer」。
  static final SupabaseClient _client = SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_x',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  /// 服务端判定的结果；与本地判分一致，避免"先闪对、后判错"。
  final bool correct;

  int submitCalls = 0;

  @override
  Future<SubmitResult> submitAnswer({
    required String sessionId,
    required String questionId,
    required SubmittedAnswer answer,
    int durationMs = 0,
    bool? selfMastered,
  }) async {
    submitCalls++;
    // 自动跳已在 PracticePrefsStore(false) 里关掉，不会留下 1 秒定时器。
    return SubmitResult(isCorrect: correct);
  }

  @override
  Future<void> saveProgress({
    required String sessionId,
    String? mode,
    Map<String, Map<String, dynamic>> answers = const {},
  }) async {}
}
