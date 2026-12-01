// 一行入口：图标 + 标题（+ 副标题）+ 右箭头。
//
// 2026-11-30 从 pages/profile/widgets/profile_entry_tile.dart 上提到 widgets/：
// 设置页与「我的」页共用，架构检查禁止跨 page import。
//
// carded = true 时自带 DuoCard（旧的独立卡片形态）；carded = false 时只画裸行，
// 由 GroupedListCard 提供「同组共用一个 border」的外框。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'duo_card.dart';
import 'duo_icon_badge.dart';

class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.icon,
    required this.label,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.danger = false,
    this.carded = true,
  });

  final IconData icon;

  final String label;

  /// 副标题：说清这一项里能改什么，比只说「编辑资料」有用。
  final String? subtitle;

  final VoidCallback? onTap;

  /// 右侧自定义内容（如转圈）；不传时是右箭头。
  final Widget? trailing;

  /// 危险动作（退出登录）：图标与文字都用 error 色。
  final bool danger;

  /// 是否自带卡片外框。分组列表里传 false。
  final bool carded;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = AppTextStyles.caption(context)
        .copyWith(color: scheme.onSurfaceVariant);

    final content = Row(
      children: [
        DuoIconBadge(
          icon: icon,
          tone: danger ? DuoIconBadgeTone.danger : DuoIconBadgeTone.brand,
          size: 40,
          filled: false,
        ),
        SizedBox(width: AppMetrics.gapMd.r),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label(
                  context,
                ).copyWith(color: danger ? scheme.error : scheme.onSurface),
              ),
              if (subtitle != null) ...[
                SizedBox(height: AppMetrics.gapXs.r),
                Text(subtitle!, maxLines: 2, style: muted),
              ],
            ],
          ),
        ),
        SizedBox(width: AppMetrics.gapSm.r),
        trailing ??
            Icon(
              Icons.chevron_right_rounded,
              size: 22.r,
              color: scheme.onSurfaceVariant,
            ),
      ],
    );

    if (carded) {
      return DuoCard(
        onTap: onTap,
        padding: EdgeInsets.symmetric(
          horizontal: AppMetrics.gapLg.r,
          vertical: AppMetrics.gapMd.r,
        ),
        child: content,
      );
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppMetrics.gapLg.r,
          vertical: AppMetrics.gapMd.r,
        ),
        child: content,
      ),
    );
  }
}
