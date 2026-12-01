// 成绩单：总分 + 逐题复盘。
//
// 三种状态在这一页合流（服务端给什么就显示什么，不做本地判断）：
//   · 待阅卷 / 阅卷中：客观分已出，主观题还是 pending，逐题列出「待阅卷」；
//   · 已出分：总分、逐题得分、标准答案（服务端这时才把答案下发）；
//   · 进行中：不该来这一页（可能是旧链接），转回答题页。
//
// 逐题复盘用的是成绩单**当时的卷面**（paper_version 快照），不是题库的当前版本：
// 题目事后改版不该让这份成绩单换个样子。

import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_result_body.dart';
import 'package:provider/provider.dart';

class ExamResultPage extends StatefulWidget {
  const ExamResultPage({super.key, required this.attemptId});

  final String attemptId;

  @override
  State<ExamResultPage> createState() => _ExamResultPageState();
}

class _ExamResultPageState extends State<ExamResultPage> {
  AsyncValue<ExamSnapshot> _state = const AsyncLoading();

  /// 逐题作答统计（paper_items.id → 统计），只在出分后取得到。
  Map<String, QuestionStat> _stats = const {};

  /// 重试时丢弃上一轮的统计响应。
  int _loadId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loadId = ++_loadId;
    setState(() => _state = const AsyncLoading());
    try {
      final snapshot = await context.read<PaperRepository>().fetchAttempt(
        widget.attemptId,
      );
      if (!mounted || loadId != _loadId) return;
      // 还没交卷：这一页没有可看的东西，送回答题页
      if (snapshot.attempt.statusValue.isOpen) {
        context.pushReplacement(AppRoutes.examAttemptOf(widget.attemptId));
        return;
      }
      // 先出成绩：逐题统计是附加信息，随后补（一次 RPC，跨境 0.4–1.5s）。
      // 等它一起回来，成绩单会白白晚一个往返才出现。
      setState(() => _state = AsyncData(snapshot));
      unawaited(_loadStats(snapshot, loadId));
    } catch (error) {
      if (!mounted) return;
      setState(() => _state = AsyncFailure(mapError(error)));
    }
  }

  /// 每题的作答统计（正确率 / 易错标识的来源）。
  ///
  /// **三项都要求出分**：没出分服务端会拒（选项分布 + 标准答案 = 答案本身，见 0078），
  /// 所以这里先看 `isFinal` 再请求。任何失败都**静默降级**为空 ——
  /// 成绩单主体（分数、逐题得分）不该因为一份附加统计而整页报错。
  Future<void> _loadStats(ExamSnapshot snapshot, int loadId) async {
    if (!snapshot.attempt.statusValue.isFinal) return;
    Map<String, QuestionStat> stats = const {};
    try {
      final result = await context.read<AnalyticsRepository>().fetchQuestionStats(
        paperId: snapshot.attempt.paperId,
      );
      stats = {for (final item in result.items) item.itemId: item};
    } catch (_) {
      // 附加信息：失败就保持空表
    }
    if (!mounted || loadId != _loadId) return;
    setState(() => _stats = stats);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('考试成绩')),
      body: SafeArea(
        child: AsyncView<ExamSnapshot>(
          state: _state,
          loadingMessage: '正在加载成绩…',
          onRetry: _load,
          builder: (snapshot) =>
              ExamResultBody(snapshot: snapshot, stats: _stats),
        ),
      ),
    );
  }
}

