// 刷题页的「评论」按钮：徽章显示本题评论数，点开抖音式评论弹层。
//
// 评论数是辅助信息：取不到就静默不显示徽章，**不挡**作答（与查重同一条口径）。
// 2026-12-01：**不再在切题时预取计数**——原来每道新题都要多打一次 RPC，
// 与答题提交抢同一条跨境链路。现在只在打开弹层后取，弹层返回的 total_count
// 顺手更新徽章；没打开过就不显示数字。
// 弹层打开时把 questionId 固定下来——即时模式答对后会 1 秒自动跳题，
// 不能让这场评论跑到下一题去。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:provider/provider.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_icon_action.dart';

class PracticeCommentButton extends StatefulWidget {
  const PracticeCommentButton({
    super.key,
    required this.questionId,
    this.color,
  });

  final String questionId;
  final Color? color;

  @override
  State<PracticeCommentButton> createState() => _PracticeCommentButtonState();
}

class _PracticeCommentButtonState extends State<PracticeCommentButton> {
  int _count = 0;
  bool _opening = false;

  @override
  void didUpdateWidget(PracticeCommentButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 切题只清掉上一题的数字，不再预取（打开弹层时才取）。
    if (oldWidget.questionId != widget.questionId) {
      setState(() => _count = 0);
    }
  }

  Future<void> _loadCount() async {
    final repository = context.read<QuestionCommentRepository>();
    try {
      final count = await repository.fetchCount(widget.questionId);
      if (mounted) setState(() => _count = count);
    } catch (_) {
      // 徽章是辅助信息：失败就保持 0，不弹错误
    }
  }

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    // 填空/主观题的键盘别压在弹层下面
    FocusManager.instance.primaryFocus?.unfocus();

    final questionId = widget.questionId;
    final repository = context.read<QuestionCommentRepository>();
    final userId = context.read<AuthStore>().userId;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => QuestionCommentsSheet(
          initialCount: _count,
          currentUserId: userId,
          load: () => repository.fetch(questionId),
          onCreate: (body) async {
            await repository.create(questionId: questionId, body: body);
          },
          onDelete: repository.delete,
          onToggleLike: repository.toggleLike,
        ),
      );
    } finally {
      _opening = false;
    }

    if (!mounted) return;
    // 关闭弹层后同步一次徽章：弹层里的列表已经把 total_count 写进仓储缓存，
    // 只有发布/删除才会让缓存失效、需要真的再问一次。
    await _loadCount();
  }

  @override
  Widget build(BuildContext context) {
    return PracticeIconAction(
      icon: Icons.chat_bubble_outline,
      tooltip: '评论',
      color: widget.color,
      badgeCount: _count,
      onPressed: _open,
    );
  }
}
