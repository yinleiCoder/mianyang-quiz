// 签到弹窗里的一列统计（连续签到 / 累计打卡 / 今日学习）。
//
// 从 checkin_prompt_dialog.dart 拆出来：后者已接近 200 行上限。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

class CheckinDialogStat extends StatelessWidget {
  const CheckinDialogStat({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.primary,
          ),
        ),
        SizedBox(height: AppMetrics.gapXs.r),
        Text(
          label,
          style: AppTextStyles.caption(
            context,
          ).copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
