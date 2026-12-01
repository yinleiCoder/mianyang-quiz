// 考试页版式：顶栏 + 左右滑动答题区 + 底栏 + （宽屏）右侧答题卡。
//
// 从 exam_stage.dart 抽出来只为控制行数（架构检查 ≤200 行）；
// 状态机仍在 ExamRunner，交互规则仍在 ExamStage。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/exam/state/exam_runner.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_answer_sheet.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_bottom_bar.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_question_area.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_top_bar.dart';

class ExamContent extends StatelessWidget {
  const ExamContent({
    super.key,
    required this.runner,
    required this.clock,
    required this.onExit,
    required this.onExpired,
    required this.onOpenAnswerSheet,
    required this.onConfirmSubmit,
    required this.onAnswerChanged,
  });

  final ExamRunner runner;
  final DateTime Function()? clock;
  final VoidCallback onExit;
  final VoidCallback onExpired;
  final VoidCallback? onOpenAnswerSheet;
  final VoidCallback onConfirmSubmit;
  final ValueChanged<SubmittedAnswer> onAnswerChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= kWideBreakpoint;
        final column = Column(
          children: [
            ExamTopBar(
              answered: runner.answeredCount,
              total: runner.total,
              progress: runner.progress,
              deadline: runner.deadline,
              clock: clock,
              itemId: runner.current.id,
              onExit: onExit,
              onExpired: onExpired,
              onOpenAnswerSheet: wide ? null : onOpenAnswerSheet,
            ),
            Expanded(
              child: SyncedPageView(
                index: runner.index,
                itemCount: runner.total,
                onPageChanged: runner.jumpTo,
                // 停稳后收起软键盘；只收文本输入框的焦点，别把页面的
                // FocusScope 一并 unfocus（那会让快捷键失效）。
                onSettled: unfocusTextInput,
                itemBuilder: (context, index) => IgnorePointer(
                  // 过渡期间两页同时可见；只有当前题可交互。
                  ignoring: index != runner.index,
                  child: ExamQuestionArea(
                    runner: runner,
                    index: index,
                    onAnswerChanged: onAnswerChanged,
                  ),
                ),
              ),
            ),
            ExamBottomBar(runner: runner, onFinish: onConfirmSubmit),
          ],
        );

        if (!wide) return column;
        return Row(
          children: [
            Expanded(child: column),
            const VerticalDivider(width: 1),
            SizedBox(
              width: 260.r,
              child: ExamAnswerSheet(runner: runner, onJump: runner.jumpTo),
            ),
          ],
        );
      },
    );
  }
}
