// 评论弹层里的错误横幅。
//
// 为什么不用 SnackBar：SnackBar 由底层 Scaffold 渲染，弹层打开时会被盖住，
// 用户只会看到"点了没反应"。内联横幅一直可见，关闭按钮也在原地。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

class CommentErrorBanner extends StatelessWidget {
  const CommentErrorBanner({
    super.key,
    required this.message,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.errorContainer,
      padding: EdgeInsets.fromLTRB(
        AppMetrics.pagePadding.r,
        AppMetrics.gapXs.r,
        AppMetrics.gapXs.r,
        AppMetrics.gapXs.r,
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 18.r, color: scheme.onErrorContainer),
          SizedBox(width: AppMetrics.gapSm.r),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.caption(context)
                  .copyWith(color: scheme.onErrorContainer),
            ),
          ),
          Semantics(
            container: true,
            child: IconButton(
              onPressed: onDismiss,
              tooltip: '关闭提示',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.close,
                size: 18.r,
                color: scheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
