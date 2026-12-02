// 学习提醒页的两个提示卡：平台不支持、通知权限被拒。
//
// 顶层函数而不是两个 widget 类：它们没有状态，也没有可复用的身份；
// 拆出去同时让 reminder_settings_page 不超过 200 行。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

Widget buildReminderUnsupportedCard(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return Container(
    padding: EdgeInsets.all(AppMetrics.gapLg.r),
    decoration: BoxDecoration(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppMetrics.radiusCard.r),
    ),
    child: Column(
      children: [
        Icon(
          Icons.notifications_off_outlined,
          size: 40.r,
          color: scheme.onSurfaceVariant,
        ),
        SizedBox(height: AppMetrics.gapMd.r),
        Text(
          '学习提醒目前仅支持 Android 客户端',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        SizedBox(height: AppMetrics.gapSm.r),
        Text(
          'Windows 版受系统通知机制限制（非应用商店包无法可靠取消已排期的通知），'
          '暂不提供该功能。',
          textAlign: TextAlign.center,
          style: AppTextStyles.caption(context)
              .copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    ),
  );
}

Widget buildReminderPermissionDeniedCard(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return Container(
    padding: EdgeInsets.all(AppMetrics.gapMd.r),
    decoration: BoxDecoration(
      color: scheme.errorContainer,
      borderRadius: BorderRadius.circular(AppMetrics.radiusCard.r),
    ),
    child: Text(
      '通知权限被拒绝。请到系统设置中允许本应用发送通知，再回来打开学习提醒。',
      style: AppTextStyles.caption(context)
          .copyWith(color: scheme.onErrorContainer),
    ),
  );
}
