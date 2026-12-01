// 答题区：题干、选项、输入框那一块（可滚动）。
//
// 2026-11-30 起由 SyncedPageView 承载：本组件只画**第 index 题**，不再依赖
// runner.current（滑动动画期间可见页不一定是 runner.index）。
// 切题过渡交给 PageView；这里保留每页的竖向滚动与按题目 id 的 key。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/practice/state/practice_runner.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_reason_card.dart';

class PracticeQuestionArea extends StatelessWidget {
  const PracticeQuestionArea({
    super.key,
    required this.runner,
    required this.index,
    required this.onAnswerChanged,
  });

  final PracticeRunner runner;

  /// 本页对应的题目下标（从 runner.runtimeAt(index) 读，不读 current）。
  final int index;

  final ValueChanged<SubmittedAnswer> onAnswerChanged;

  @override
  Widget build(BuildContext context) {
    final runtime = runner.runtimeAt(index);
    final graded = runtime.isGraded;
    final instant = runner.mode.gradesImmediately;
    final reason = runner.reasonFor(runtime.item.questionId);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppMetrics.pagePadding,
        vertical: AppMetrics.gapLg,
      ),
      child: Column(
        key: ValueKey(runtime.item.questionId),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 题型标注在题干**之前**。答题卡在宽屏是右侧常驻面板、窄屏要拉开才看得到，
          // 而题型直接决定"选一个还是选多个" —— 不摆在眼前就会出现多选当单选做。
          Align(
            alignment: Alignment.centerLeft,
            child: DuoChip(
              label: questionTypeFrom(runtime.item.qtype).label,
              tone: DuoChipTone.neutral,
              dense: true,
            ),
          ),
          if (reason != null) ...[
            SizedBox(height: AppMetrics.gapMd.r),
            PracticeReasonCard(reason: reason),
          ],
          SizedBox(height: AppMetrics.gapMd.r),
          QuestionView(
            qtype: runtime.item.qtype,
            content: runtime.item.content,
            answer: runtime.draft,
            onAnswerChanged: onAnswerChanged,
            shuffledKeys: runtime.displayOrder,
            reveal: graded ? AnswerReveal.graded : AnswerReveal.none,
            readOnly: instant && graded,
            selfMastered: runtime.selfMastered,
            onSelfAssessed: runner.setSelfMastered,
          ),
          // 判完就把标准答案与解析摆出来——**即时模式的意义就在这里**：
          // 学生做完一道立刻知道错在哪，而不是交卷后翻复盘。
          if (graded) ...[
            SizedBox(height: AppMetrics.gapXl.r),
            AnalysisView(
              content: runtime.item.content,
              optionOrder: runtime.displayOrder,
            ),
          ],
        ],
      ),
    );
  }
}
