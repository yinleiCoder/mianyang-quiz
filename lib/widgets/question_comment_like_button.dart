// 评论的点赞按钮：先在本地翻转，再用服务端返回的计数校准。
//
// 为什么自己持有状态而不是让列表重载：点赞是高频轻动作，列表重载会让整屏
// 评论闪一下；失败时回滚并交给外层显示内联错误（弹层里 SnackBar 会被盖住）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';

class QuestionCommentLikeButton extends StatefulWidget {
  const QuestionCommentLikeButton({
    super.key,
    required this.likeCount,
    required this.liked,
    required this.onToggle,
    this.onError,
  });

  final int likeCount;
  final bool liked;

  /// 调服务端切换，返回切换后的最新点赞数。
  final Future<int> Function() onToggle;

  /// 失败回调（参数是给用户看的中文）。由弹层显示成内联横幅。
  final ValueChanged<String>? onError;

  @override
  State<QuestionCommentLikeButton> createState() =>
      _QuestionCommentLikeButtonState();
}

class _QuestionCommentLikeButtonState extends State<QuestionCommentLikeButton> {
  late int _count = widget.likeCount;
  late bool _liked = widget.liked;
  bool _busy = false;

  @override
  void didUpdateWidget(QuestionCommentLikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 列表静默重载后以服务端数据为准；请求在途时不要覆盖乐观状态
    if (!_busy &&
        (oldWidget.likeCount != widget.likeCount ||
            oldWidget.liked != widget.liked)) {
      _count = widget.likeCount;
      _liked = widget.liked;
    }
  }

  Future<void> _toggle() async {
    if (_busy) return;
    final beforeLiked = _liked;
    final beforeCount = _count;
    final nextCount = beforeCount + (beforeLiked ? -1 : 1);
    setState(() {
      _busy = true;
      _liked = !beforeLiked;
      _count = nextCount < 0 ? 0 : nextCount;
    });
    try {
      final count = await widget.onToggle();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _count = count < 0 ? 0 : count;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _liked = beforeLiked;
        _count = beforeCount;
      });
      widget.onError?.call(mapError(error).message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = _liked ? scheme.error : scheme.onSurfaceVariant;
    return Semantics(
      // 弹层里每条评论都有一枚点赞 Tooltip，相邻节点必须各自成容器，
      // 否则 Windows 无障碍桥会把它们并成一个（flutter/flutter#197194）
      container: true,
      button: true,
      label: _liked ? '取消点赞，当前 $_count 赞' : '点赞，当前 $_count 赞',
      child: Tooltip(
        message: _liked ? '取消点赞' : '点赞',
        child: InkWell(
          onTap: _busy ? null : _toggle,
          borderRadius: BorderRadius.circular(AppMetrics.radiusFull.r),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppMetrics.gapSm.r,
              vertical: AppMetrics.gapXs.r,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _liked ? Icons.favorite : Icons.favorite_border,
                  size: 16.r,
                  color: color,
                ),
                if (_count > 0) ...[
                  SizedBox(width: AppMetrics.gapXs.r),
                  Text(
                    '$_count',
                    style: AppTextStyles.caption(context)
                        .copyWith(color: color),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
