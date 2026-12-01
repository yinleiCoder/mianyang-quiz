// 评论列表主体：加载 / 错误 / 空态 / 列表与「仅显示最近 N 条」提示。
//
// 无状态：数据与回调全部由弹层传入（弹层管计数、发布与删除）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/empty_state.dart';
import 'package:mianyang_quiz/widgets/error_state.dart';
import 'package:mianyang_quiz/widgets/loading_state.dart';
import 'package:mianyang_quiz/widgets/question_comment_tile.dart';

class QuestionCommentListBody extends StatelessWidget {
  const QuestionCommentListBody({
    super.key,
    required this.comments,
    required this.totalCount,
    required this.loading,
    required this.error,
    required this.currentUserId,
    required this.onRetry,
    required this.onRefresh,
    required this.onToggleLike,
    required this.onDelete,
    required this.onLikeError,
  });

  final List<QuestionComment> comments;

  /// 截断前的总数：大于列表长度时在尾部提示「仅显示最近 N 条」。
  final int totalCount;

  final bool loading;

  /// 首次加载失败的文案；已有列表时的操作失败走弹层的横幅。
  final String? error;

  final String? currentUserId;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final Future<int> Function(String commentId) onToggleLike;
  final ValueChanged<QuestionComment> onDelete;
  final ValueChanged<String> onLikeError;

  @override
  Widget build(BuildContext context) {
    if (loading && comments.isEmpty) {
      return const LoadingState(message: '正在加载评论…');
    }
    if (error != null && comments.isEmpty) {
      return ErrorState(message: error!, onRetry: onRetry);
    }
    if (comments.isEmpty) {
      return const EmptyState(
        icon: Icons.chat_bubble_outline,
        title: '还没有评论',
        message: '说说你的想法，和同学一起讨论。',
      );
    }

    final showCap = totalCount > comments.length;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: AppMetrics.pagePadding.r),
        itemCount: comments.length + (showCap ? 1 : 0),
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          if (index == comments.length) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: AppMetrics.gapMd.r),
              child: Text(
                '仅显示最近 ${comments.length} 条评论',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }
          final comment = comments[index];
          return QuestionCommentTile(
            comment: comment,
            isMine: currentUserId != null && comment.authorId == currentUserId,
            onToggleLike: () => onToggleLike(comment.id),
            onLikeError: onLikeError,
            onDelete: () => onDelete(comment),
          );
        },
      ),
    );
  }
}
