// 空状态：没有数据时的整屏占位。
//
// 职责：插图 + 一句话 + 一个可选动作，回答「这里为什么空、下一步能做什么」。
// 不负责：出错（ErrorState）与加载中（LoadingState），也刻意不管滚动——
// 它只占满父级给的空间，放进 ListView 还是 Column 都能用。
//
// 插图口径（2026-12-01 用户要求）：
//   · 默认播放 没有数据.json；
//   · 需要更贴场景时可传 illustration（一般用 AppPanda 的某只熊猫）；
//   · 紧凑/管理型场景（如「题目已被删除」这种坏资源）传 showIllustration:false
//     回到原来的中性图标。
//
// 文案要求：与其写「暂无数据」，不如写「做完第一套题，错题会自动收进这里」。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/app_lottie.dart';
import 'package:mianyang_quiz/widgets/duo_icon_badge.dart';
import 'package:mianyang_quiz/widgets/max_width_box.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.illustration,
    this.showIllustration = true,
    this.action,
  });

  final String title;

  /// 补充说明，建议写清"怎么让它不空"。
  final String? message;

  /// 图标，可选；仅在 showIllustration:false 时使用。
  final IconData? icon;

  /// 自定义插图（一般传 AppPanda）；不传就播放没有数据动画。
  final Widget? illustration;

  /// 是否显示插图；false 时回退到 [icon] 徽章。
  final bool showIllustration;

  /// 推荐动作（如「去练习」），可选。
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final body = AppTextStyles.body(context)
        .copyWith(color: scheme.onSurfaceVariant);

    return Center(
      child: MaxWidthBox(
        alignment: Alignment.center,
        child: Padding(
          padding: EdgeInsets.all(AppMetrics.gapXl.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (illustration != null) ...[
                illustration!,
                SizedBox(height: AppMetrics.gapLg.r),
              ] else if (showIllustration) ...[
                AppLottie(
                  key: const ValueKey('empty-lottie'),
                  asset: AppAnimations.empty,
                  width: 128.r,
                  height: 128.r,
                ),
                SizedBox(height: AppMetrics.gapLg.r),
              ] else if (icon != null) ...[
                DuoIconBadge(
                  icon: icon!,
                  tone: DuoIconBadgeTone.neutral,
                  size: 64,
                ),
                SizedBox(height: AppMetrics.gapLg.r),
              ],
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.sectionTitle(context),
              ),
              if (message != null) ...[
                SizedBox(height: AppMetrics.gapSm.r),
                Text(message!, textAlign: TextAlign.center, style: body),
              ],
              if (action != null) ...[
                SizedBox(height: AppMetrics.gapXl.r),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
