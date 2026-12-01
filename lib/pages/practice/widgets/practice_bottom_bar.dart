// 练习页底部操作区：按当前模式与判定状态决定显示哪一条。
//
// 单独成文件而不是写在舞台里：这四种形态（作答 / 反馈 / 翻页 / 交卷）的分支
// 与"什么时候自动判题"是两件事，混在一起会让舞台既管规则又管排版。
//
// 本组件只做**选择与组装**：三条 bar 仍是"只排版、不取数"的哑组件，
// 收藏 / 报告 / 答题卡 / 评论在这里组装成插槽后传下去。
//
// 2026-11-30 用户口径（参考 docs/参考软件效果图/答题页按钮参考.jpg）：
//   · 「检查」不再独占一行，改名「作答」并靠右；
//   · 收藏与答题卡并到同一行左侧；答题卡从顶栏移到此处（宽屏仍是右侧常驻面板）。
//
// 2026-12-01 用户口径：
//   · 这题有问题 → 报告，移到收藏右侧；
//   · 右侧（作答左边）新增评论按钮；
//   · 辅助动作全部改成图标按钮。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/pages/practice/state/practice_runner.dart';
import 'package:mianyang_quiz/pages/practice/widgets/batch_nav_bar.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_check_bar.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_comment_button.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_favorite_button.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_feedback_bar.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_icon_action.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_report_button.dart';

class PracticeBottomBar extends StatelessWidget {
  const PracticeBottomBar({
    super.key,
    required this.runner,
    required this.checking,
    required this.finishing,
    required this.onCheck,
    required this.onContinue,
    required this.onFinish,
    required this.onOpenAnswerSheet,
  });

  final PracticeRunner runner;

  /// 正在提交（即时模式的「作答」之后）。
  final bool checking;

  /// 正在交卷（整卷）。
  final bool finishing;

  final VoidCallback onCheck;
  final VoidCallback onContinue;
  final VoidCallback onFinish;

  /// 打开答题卡。null = 宽屏（答题卡常驻右侧）或不需要入口。
  final VoidCallback? onOpenAnswerSheet;

  @override
  Widget build(BuildContext context) {
    final runtime = runner.current;
    final item = runtime.item;
    final unanswered = runner.total - runner.answeredCount;
    final openAnswerSheet = onOpenAnswerSheet;

    final actions = <Widget>[
      PracticeFavoriteButton(questionId: item.questionId),
      PracticeReportButton(
        questionId: item.questionId,
        versionId: item.versionId,
      ),
      if (openAnswerSheet != null)
        PracticeIconAction(
          icon: Icons.grid_view_rounded,
          tooltip: '答题卡',
          badgeCount: unanswered,
          onPressed: openAnswerSheet,
        ),
    ];
    final comment = PracticeCommentButton(
      key: ValueKey('practice-comments-${item.questionId}'),
      questionId: item.questionId,
    );

    if (runner.mode == PracticeMode.batch) {
      return BatchNavBar(
        runner: runner,
        busy: finishing,
        onFinish: onFinish,
        actions: actions,
        comment: comment,
      );
    }

    // 即时模式：未判定给「作答」，已判定给反馈条
    if (!runtime.isGraded) {
      return PracticeCheckBar(
        enabled: runtime.isAnswered,
        busy: checking || runtime.submitting,
        actions: actions,
        comment: comment,
        onCheck: onCheck,
      );
    }
    return PracticeFeedbackBar(
      correct: runtime.verdict == true,
      isLast: runner.isLast,
      // 末题的「完成」就是交卷：慢网络下必须让用户看出"点到了、正在交"
      busy: finishing,
      actions: actions,
      comment: comment,
      onContinue: onContinue,
    );
  }
}
