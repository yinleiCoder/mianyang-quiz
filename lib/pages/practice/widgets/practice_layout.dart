// 练习页的版式：顶栏 + 左右滑动的答题区 + 底部操作区 + 答题卡。
//
// 从 PracticeStage 里抽出来，两者分工是：
//   · 本文件只管"东西摆在哪"——宽屏把答题卡常驻在右侧，窄屏收进底部操作区；
//   · PracticeStage 管"什么时候发生什么"（自动判题、交卷、退出）。
//
// 2026-11-30 起答题区是 SyncedPageView：左右滑动翻题，runner.index 是唯一事实来源。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/practice/state/practice_runner.dart';
import 'package:mianyang_quiz/pages/practice/widgets/answer_sheet.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_bottom_bar.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_question_area.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_top_bar.dart';

/// 窄屏的答题卡：底部弹层。点格子即关，回到题目继续答。
Future<void> _openAnswerSheet(BuildContext context, PracticeRunner runner) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => ConstrainedBox(
      // 最多占 70% 高：题量 100 时答题卡会很长，留出上方题目区让人知道
      // "这是从哪儿弹出来的"，也避免整屏被表格占满
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(sheetContext).size.height * 0.7,
      ),
      child: AnswerSheet(
        runner: runner,
        onJump: (index) {
          Navigator.of(sheetContext).pop();
          runner.jumpTo(index);
        },
      ),
    ),
  );
}

class PracticeLayout extends StatelessWidget {
  const PracticeLayout({
    super.key,
    required this.runner,
    required this.checking,
    required this.finishing,
    required this.onAnswerChanged,
    required this.onExit,
    required this.onCheck,
    required this.onContinue,
    required this.onFinish,
  });

  final PracticeRunner runner;
  final bool checking;

  /// 交卷在途（按钮转圈并挡住重复点击，见 PracticeStage._finishing）。
  final bool finishing;
  final ValueChanged<SubmittedAnswer> onAnswerChanged;
  final VoidCallback onExit;
  final VoidCallback onCheck;
  final VoidCallback onContinue;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 宽屏：答题卡常驻右侧；窄屏：底部操作区一个按钮开弹层
        final wide = constraints.maxWidth >= kWideBreakpoint;
        final openAnswerSheet = wide
            ? null
            : () => _openAnswerSheet(context, runner);

        final column = Column(
          children: [
            PracticeTopBar(
              // 「已做/总数」，**不是当前题号**：学生能从答题卡跳着做，
              // 显示题号会出现"第 3 题 / 共 20"却又做了 8 道这种自相矛盾的读数
              answered: runner.answeredCount,
              total: runner.total,
              progress: runner.progress,
              runner: runner,
              onExit: onExit,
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
                  // 动画过渡期间两页同时可见；只有当前题可交互，
                  // 否则手指在旧页上的点击会改到"现在这题"。
                  ignoring: index != runner.index,
                  child: PracticeQuestionArea(
                    runner: runner,
                    index: index,
                    onAnswerChanged: onAnswerChanged,
                  ),
                ),
              ),
            ),
            // 底部操作区的四种形态由 PracticeBottomBar 内部选择
            PracticeBottomBar(
              runner: runner,
              checking: checking,
              finishing: finishing,
              onCheck: onCheck,
              onContinue: onContinue,
              onFinish: onFinish,
              onOpenAnswerSheet: openAnswerSheet,
            ),
          ],
        );

        if (!wide) return column;
        return Row(
          children: [
            Expanded(child: column),
            const VerticalDivider(width: 1),
            SizedBox(
              width: 260.r,
              child: AnswerSheet(runner: runner, onJump: runner.jumpTo),
            ),
          ],
        );
      },
    );
  }
}
