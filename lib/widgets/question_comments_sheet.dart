// 题目评论弹层：抖音式评论区（标题 + 列表 + 底部输入栏）。
//
// 共享组件只收数据与回调（不 import apis/state），仓储接线在刷题页的
// PracticeCommentButton 里完成——与 QuestionReportSheet 同一分层口径。
//
// 弹层内的错误**不用 SnackBar**：SnackBar 由底层 Scaffold 渲染，会被弹层盖住。
// 点赞/删除失败用列表上方的内联横幅，发布失败在输入栏里显示。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/comment_error_banner.dart';
import 'package:mianyang_quiz/widgets/question_comment_composer.dart';
import 'package:mianyang_quiz/widgets/question_comment_list_body.dart';

typedef CommentsLoader = Future<List<QuestionComment>> Function();
typedef CommentCreator = Future<void> Function(String body);
typedef CommentDeleter = Future<void> Function(String commentId);
typedef CommentLiker = Future<int> Function(String commentId);

class QuestionCommentsSheet extends StatefulWidget {
  const QuestionCommentsSheet({
    super.key,
    required this.initialCount,
    required this.currentUserId,
    required this.load,
    required this.onCreate,
    required this.onDelete,
    required this.onToggleLike,
  });

  /// 打开弹层时按钮上已知的评论数（头部计数从这里起算，不依赖列表长度）。
  final int initialCount;

  /// 当前用户 uid；用来判断哪条评论显示删除。
  final String? currentUserId;

  final CommentsLoader load;
  final CommentCreator onCreate;
  final CommentDeleter onDelete;
  final CommentLiker onToggleLike;

  @override
  State<QuestionCommentsSheet> createState() => _QuestionCommentsSheetState();
}

class _QuestionCommentsSheetState extends State<QuestionCommentsSheet> {
  List<QuestionComment> _comments = const [];
  late int _count = widget.initialCount;
  bool _loading = true;
  String? _error;

  /// 点赞/删除失败的内联横幅；下一次成功操作时清掉。
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final comments = await widget.load();
      if (!mounted) return;
      setState(() {
        _comments = comments;
        _loading = false;
        _error = null;
        // 列表最多 100 条：头部计数不能被截断，取已知数与实际条数的较大者
        if (comments.length > _count) _count = comments.length;
      });
    } catch (error) {
      if (!mounted) return;
      final message = mapError(error).message;
      setState(() {
        _loading = false;
        if (silent) {
          _actionError = message;
        } else {
          _error = message;
        }
      });
    }
  }

  Future<void> _post(String body) async {
    await widget.onCreate(body);
    if (!mounted) return;
    setState(() {
      _count += 1;
      _actionError = null;
    });
    await _load(silent: true);
  }

  Future<void> _delete(QuestionComment comment) async {
    try {
      await widget.onDelete(comment.id);
      if (!mounted) return;
      setState(() {
        _comments = _comments.where((c) => c.id != comment.id).toList();
        _count = _count > 0 ? _count - 1 : 0;
        _actionError = null;
      });
      await _load(silent: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _actionError = mapError(error).message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final raw =
        MediaQuery.sizeOf(context).height -
        MediaQuery.paddingOf(context).top -
        bottomInset;
    final available = raw > 0 ? raw : 0.0;
    final height = available < 280 ? available : available * 0.78;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppMetrics.pagePadding.r,
                0,
                AppMetrics.gapSm.r,
                AppMetrics.gapSm.r,
              ),
              child: Row(
                children: [
                  Text(
                    '评论 $_count',
                    style: AppTextStyles.sectionTitle(context),
                  ),
                  const Spacer(),
                  Semantics(
                    container: true,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: '关闭',
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (_actionError != null)
              CommentErrorBanner(
                message: _actionError!,
                onDismiss: () => setState(() => _actionError = null),
              ),
            Expanded(
              child: QuestionCommentListBody(
                comments: _comments,
                totalCount: _count,
                loading: _loading,
                error: _error,
                currentUserId: widget.currentUserId,
                onRetry: () => _load(),
                onRefresh: () => _load(),
                onToggleLike: widget.onToggleLike,
                onDelete: _delete,
                onLikeError: (message) =>
                    setState(() => _actionError = message),
              ),
            ),
            QuestionCommentComposer(onSend: _post),
          ],
        ),
      ),
    );
  }
}
