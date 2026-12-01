// 一条题目评论：头像 + 姓名 + 正文 + 相对时间 + 点赞；自己的评论多一个删除入口。
//
// 纯展示组件：点赞与删除都交给回调（弹层负责确认与重载），本文件不取数。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/question_comment_like_button.dart';
import 'package:mianyang_quiz/widgets/user_avatar.dart';

class QuestionCommentTile extends StatelessWidget {
  const QuestionCommentTile({
    super.key,
    required this.comment,
    required this.isMine,
    required this.onToggleLike,
    required this.onDelete,
    this.onLikeError,
  });

  final QuestionComment comment;

  /// 当前登录用户是不是这条评论的作者（决定是否显示删除）。
  final bool isMine;

  /// 切换点赞，返回最新点赞数。
  final Future<int> Function() onToggleLike;

  /// 删除入口；null 时不显示。点击后先弹确认，确认了才调用它。
  final VoidCallback? onDelete;

  /// 点赞失败时交给弹层的提示回调。
  final ValueChanged<String>? onLikeError;

  /// 删除是不可逆动作：先确认，再交给调用方真正删除。
  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除这条评论？'),
        content: const Text('删除后无法恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true) onDelete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppMetrics.gapMd.r),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(
            initial: comment.initial,
            avatarUrl: comment.authorAvatarUrl,
            size: 36,
          ),
          SizedBox(width: AppMetrics.gapMd.r),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        comment.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label(context)
                            .copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    if (isMine && onDelete != null)
                      Semantics(
                        container: true,
                        child: IconButton(
                          onPressed: () => _confirmDelete(context),
                          tooltip: '删除评论',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.delete_outline,
                            size: 18.r,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  comment.body,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.45,
                    color: scheme.onSurface,
                  ),
                ),
                SizedBox(height: AppMetrics.gapSm.r),
                Row(
                  children: [
                    Text(
                      Formatters.relative(comment.createdAt),
                      style: AppTextStyles.caption(context)
                          .copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const Spacer(),
                    QuestionCommentLikeButton(
                      likeCount: comment.likeCount,
                      liked: comment.likedByMe,
                      onToggle: onToggleLike,
                      onError: onLikeError,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
