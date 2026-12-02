// 「当前设备」徽标：设备列表与详情里共用（2026-12-02，0159）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

class CurrentDeviceBadge extends StatelessWidget {
  const CurrentDeviceBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppMetrics.gapSm.r,
        vertical: 2.r,
      ),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: Text(
        '当前设备',
        style: AppTextStyles.caption(context).copyWith(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
