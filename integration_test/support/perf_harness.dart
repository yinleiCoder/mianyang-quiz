// 性能基线用的离线夹具：不碰真实网络，只把练习 / 考试舞台与答题卡
// 以真实布局（1280×800 或 390×844）挂起来，交给 watchPerformance 采帧。
//
// 为什么不用真实账号：性能数据只关心渲染路径；真实网络会让「这一帧是
// 布局慢还是接口慢」混在一起，而且每次跑的数字都不一样。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/exam/state/exam_runner.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_stage.dart';
import 'package:mianyang_quiz/pages/practice/state/practice_runner.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_stage.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 不发任何网络请求的假客户端（autoRefreshToken 关掉，避免周期定时器）。
SupabaseClient perfFakeClient() => SupabaseClient(
  'https://example.supabase.co',
  'sb_publishable_x',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

/// 静音音效：舞台会真的调 SfxService，性能采集不需要音频通道参与。
class SilentSfx extends SfxService {
  @override
  Future<void> selectOption() async {}
  @override
  Future<void> correct() async {}
  @override
  Future<void> wrong() async {}
  @override
  Future<void> finish() async {}
  @override
  Future<void> quit() async {}
}

class PerfPracticeRepository extends PracticeRepository {
  PerfPracticeRepository() : super(perfFakeClient());

  @override
  Future<PracticeSessionSnapshot> fetchSession(String sessionId) async =>
      buildPracticeSnapshot();

  @override
  Future<void> saveProgress({
    required String sessionId,
    String? mode,
    Map<String, Map<String, dynamic>> answers = const {},
  }) async {}

  @override
  Future<SubmitResult> submitAnswer({
    required String sessionId,
    required String questionId,
    required SubmittedAnswer answer,
    int durationMs = 0,
    bool? selfMastered,
  }) async => const SubmitResult(isCorrect: true);

  @override
  Future<FinishSummary> finishSession({
    required String sessionId,
    int? durationMs,
  }) async => const FinishSummary();

  @override
  Future<void> abandonSession(String sessionId) async {}
}

class PerfPaperRepository extends PaperRepository {
  PerfPaperRepository() : super(perfFakeClient());

  @override
  Future<void> saveExamDrafts({
    required String attemptId,
    required Map<String, Map<String, dynamic>> answers,
  }) async {}

  @override
  Future<void> pauseAttempt(String attemptId) async {}
}

/// 20 道形状真实（题干 + 4 个选项）的单选，够铺满列表与答题卡。
PracticeSessionSnapshot buildPracticeSnapshot({int itemCount = 20}) =>
    PracticeSessionSnapshot(
      sessionId: 'perf-s1',
      source: 'all',
      status: 'active',
      totalCount: itemCount,
      answeredCount: 0,
      correctCount: 0,
      items: [
        for (var i = 1; i <= itemCount; i++)
          PracticeItem(
            seq: i,
            questionId: 'perf-q$i',
            versionId: 'perf-v$i',
            qtype: 'single_choice',
            content: QuestionContent(
              stem: [Block.text(text: '第 $i 题：下列关于汽车发动机冷却系统工作原理的说法中，正确的是哪一项？')],
              options: [
                QuestionOption(
                  key: 'A',
                  label: [Block.text(text: 'A 选项 $i')],
                ),
                QuestionOption(
                  key: 'B',
                  label: [Block.text(text: 'B 选项 $i')],
                ),
                QuestionOption(
                  key: 'C',
                  label: [Block.text(text: 'C 选项 $i')],
                ),
                QuestionOption(
                  key: 'D',
                  label: [Block.text(text: 'D 选项 $i')],
                ),
              ],
              answer: const ServerAnswer.choice(keys: ['B']),
            ),
          ),
      ],
    );

PracticeRunner buildPracticeRunner({int itemCount = 20}) => PracticeRunner(
  repository: PerfPracticeRepository(),
  snapshot: buildPracticeSnapshot(itemCount: itemCount),
  mode: PracticeMode.instant,
);

ExamSnapshot buildExamSnapshot(DateTime now, {int itemCount = 20}) =>
    ExamSnapshot(
      attempt: ExamAttempt(
        id: 'perf-a1',
        paperId: 'perf-p1',
        paperVersionId: 'perf-v1',
        startedAt: now,
        deadlineAt: now.add(const Duration(hours: 1)),
        fullScore: itemCount * 5,
      ),
      paper: ExamPaper(
        versionId: 'perf-v1',
        paperId: 'perf-p1',
        title: '性能基准卷',
        durationMinutes: 60,
        totalScore: itemCount * 5,
        sections: [
          ExamSection(
            id: 'perf-sec1',
            seqLabel: '一',
            title: '单项选择题',
            sectionScore: itemCount * 5,
            items: [
              for (var i = 1; i <= itemCount; i++)
                ExamItem(
                  id: 'perf-i$i',
                  seq: i,
                  qtype: 'single_choice',
                  score: 5,
                  scoreUnits: const [5],
                  content: QuestionContent(
                    stem: [
                      Block.text(text: '第 $i 题：下列关于汽车发动机冷却系统工作原理的说法中，正确的是哪一项？'),
                    ],
                    options: [
                      QuestionOption(
                        key: 'A',
                        label: [Block.text(text: 'A 选项 $i')],
                      ),
                      QuestionOption(
                        key: 'B',
                        label: [Block.text(text: 'B 选项 $i')],
                      ),
                      QuestionOption(
                        key: 'C',
                        label: [Block.text(text: 'C 选项 $i')],
                      ),
                      QuestionOption(
                        key: 'D',
                        label: [Block.text(text: 'D 选项 $i')],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );

ExamRunner buildExamRunner(DateTime now, {int itemCount = 20}) => ExamRunner(
  repository: PerfPaperRepository(),
  snapshot: buildExamSnapshot(now, itemCount: itemCount),
  clock: () => now,
);

/// 与真机一致的壳：桌面端关屏幕缩放（ScreenUtilInit 必须同时传两个开关）。
Widget perfScreen(Widget home, {Size designSize = const Size(1280, 800)}) =>
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: home),
      ),
    );

Widget practiceStageApp(PracticeRunner runner) {
  final client = perfFakeClient();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SfxService>.value(value: SilentSfx()),
      ChangeNotifierProvider<PracticePrefsStore>.value(
        // 关掉答对 1 秒自动跳题：采集只量「点选 → 反馈」，不要把等待也算进帧。
        value: PracticePrefsStore(false),
      ),
      ChangeNotifierProvider<FavoriteStore>.value(
        value: FavoriteStore(FavoriteRepository(client)),
      ),
      Provider<QuestionCommentRepository>.value(
        value: QuestionCommentRepository(client),
      ),
    ],
    child: Scaffold(
      body: SafeArea(child: PracticeStage(runner: runner)),
    ),
  );
}

Widget examStageApp(ExamRunner runner, DateTime now) =>
    ChangeNotifierProvider<SfxService>.value(
      value: SilentSfx(),
      child: Scaffold(
        body: SafeArea(
          child: ExamStage(runner: runner, clock: () => now),
        ),
      ),
    );
