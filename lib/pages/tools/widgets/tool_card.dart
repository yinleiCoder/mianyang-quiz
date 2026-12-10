// 工具箱里的一张工具卡：图标徽章 + 名称 + 一句说明。
//
// onTap 为 null 的是「敬请期待」占位卡：整张卡不可点，右上角挂一个灰标签。
// 不负责宫格列数与间距（ToolsPage 的 GridView 决定）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class ToolCard extends StatelessWidget {
  const ToolCard({
    super.key,
    required this.icon,
    required this.label,
    required this.caption,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String caption;

  /// null = 尚未上线，整卡不可点。
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;

    return DuoCard(
      onTap: onTap,
      padding: EdgeInsets.all(AppMetrics.gapMd.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DuoIconBadge(
                icon: icon,
                size: 42.r,
                tone: enabled
                    ? DuoIconBadgeTone.brand
                    : DuoIconBadgeTone.neutral,
                filled: enabled,
              ),
              const Spacer(),
              if (!enabled) const DuoChip(label: '敬请期待', dense: true),
            ],
          ),
          const Spacer(),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.label(context)
                .copyWith(color: scheme.onSurface),
          ),
          SizedBox(height: AppMetrics.gapXs.r),
          Text(
            caption,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption(context)
                .copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
