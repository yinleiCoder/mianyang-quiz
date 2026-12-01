// 评论输入栏：固定在弹层底部，键盘弹起时随之上移。
//
// 只负责"写和发"：清空输入框、发送中禁用、失败在栏内显示一行错误。
// 发送成功后的列表刷新由弹层负责（见 question_comments_sheet.dart）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';

class QuestionCommentComposer extends StatefulWidget {
  const QuestionCommentComposer({super.key, required this.onSend});

  /// 发送回调。成功后本组件清空输入框；失败抛异常，由本组件显示错误行。
  final Future<void> Function(String body) onSend;

  @override
  State<QuestionCommentComposer> createState() =>
      _QuestionCommentComposerState();
}

class _QuestionCommentComposerState extends State<QuestionCommentComposer> {
  final _controller = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canSend => _controller.text.trim().isNotEmpty && !_sending;

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSend(body);
      if (!mounted) return;
      _controller.clear();
      setState(() => _sending = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = mapError(error).message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        padding: EdgeInsets.fromLTRB(
          AppMetrics.gapLg.r,
          AppMetrics.gapSm.r,
          AppMetrics.gapSm.r,
          AppMetrics.gapSm.r,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null)
              Padding(
                padding: EdgeInsets.only(bottom: AppMetrics.gapXs.r),
                child: Text(
                  _error!,
                  style: AppTextStyles.caption(context)
                      .copyWith(color: scheme.error),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: !_sending,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: QuestionComment.maxBodyLength,
                    // 不显示右下角计数器：输入栏已经有发送键，计数器会把栏撑高
                    buildCounter: (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => null,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: '发条评论，和大家一起讨论',
                      filled: true,
                      fillColor: scheme.surfaceContainerHighest,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: AppMetrics.gapLg.r,
                        vertical: AppMetrics.gapMd.r,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppMetrics.radiusExtraLarge.r,
                        ),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: AppMetrics.gapXs.r),
                Semantics(
                  container: true,
                  child: IconButton(
                    onPressed: _canSend ? _send : null,
                    tooltip: '发送',
                    icon: _sending
                        ? SizedBox(
                            width: 18.r,
                            height: 18.r,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
