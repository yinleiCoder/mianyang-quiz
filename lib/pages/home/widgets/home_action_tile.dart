// 首页工作台的一格入口（2026-12-01 从整行按钮改成宫格）。
//
// 两种视觉二选一（assert 保证）：
//   · 熊猫插画：开始练习 / 参加考试两格，插画放大、允许超出卡片上下边界。
//     所以插画是 Stack 里的独立 Positioned 子项，不放进 DuoCard 的 ClipRRect。
//   · Material 图标：其余入口（2026-12-10 用户口径）。徽章仍放右侧，
//     与熊猫卡的视觉列对齐；不写文件名，图标由 HomeActions 直接给 IconData。
//
// 不负责：宫格的列数与间距（HomeActions 的 SliverGrid 决定）。

import 'dart:math' as math;

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class HomeActionTile extends StatelessWidget {
  const HomeActionTile({
    super.key,
    required this.label,
    required this.onTap,
    this.pandaAsset,
    this.icon,
    this.tooltip,
    this.largeImage = false,
  }) : assert(
         (pandaAsset == null) != (icon == null),
         'pandaAsset 与 icon 必须恰好给一个',
       ),
       assert(!largeImage || pandaAsset != null, '只有熊猫插画卡可以放大');

  final String label;

  /// AppPandas 里的某个 SVG 路径；与 [icon] 二选一。
  final String? pandaAsset;

  /// Material 图标；与 [pandaAsset] 二选一。
  final IconData? icon;

  final VoidCallback onTap;

  /// 长按/悬停提示（快捷方式说明用），为 null 时不包 Tooltip。
  final String? tooltip;

  /// 放大插画（开始练习 / 参加考试）。大图允许超出卡片高度，不被裁剪。
  final bool largeImage;

  @override
  Widget build(BuildContext context) {
    final tile = icon != null
        ? _buildIconTile(context)
        : _buildPandaTile(context);
    return _wrap(tile);
  }

  Widget _buildIconTile(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DuoCard(
      onTap: onTap,
      padding: EdgeInsets.symmetric(
        horizontal: AppMetrics.gapMd.r,
        vertical: AppMetrics.gapSm.r,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label(context)
                  .copyWith(color: scheme.onSurface),
            ),
          ),
          SizedBox(width: AppMetrics.gapXs.r),
          DuoIconBadge(icon: icon!, size: 44.r),
        ],
      ),
    );
  }

  Widget _buildPandaTile(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // 大图时收窄左内边距：窄屏两列下，标签仍要能放下「开始练习」四个字。
    final leftPadding = largeImage ? AppMetrics.gapSm.r : AppMetrics.gapMd.r;

    return LayoutBuilder(
      builder: (context, constraints) {
        // 插画的最大宽度反过来受标签约束：至少给标签留 60（四个 14sp 汉字 + 余量），
        // 剩下的才给插画。宽度够时封顶 110（比 96 高的卡片再大一点，允许上下溢出）；
        // 窄屏（320）自动收到 64 左右，不会把「开始练习」挤成两行。
        final textReserve = 60.r;
        final availableForImage =
            constraints.maxWidth - leftPadding - AppMetrics.gapXs.r;
        final imageSize = largeImage
            ? math.min(110.r, math.max(52.r, availableForImage - textReserve))
            : 52.r;
        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 96.r;
        // 垂直居中。大图比卡片高时 top 为负，靠 Stack 的 Clip.none 画到卡片外。
        final top = (height - imageSize) / 2;
        return Stack(
          // 普通入口的插画也走同一条路径：卡片仍然吃满宫格给的约束，
          // 插画作为 Positioned 子项不会被 DuoCard 的圆角裁剪。
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            DuoCard(
              onTap: onTap,
              padding: EdgeInsets.fromLTRB(
                leftPadding,
                AppMetrics.gapSm.r,
                AppMetrics.gapXs.r,
                AppMetrics.gapSm.r,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label(context)
                          .copyWith(color: scheme.onSurface),
                    ),
                  ),
                  // 只占位、不绘制：真正的插画在下面的 Positioned 里。
                  SizedBox(width: imageSize),
                ],
              ),
            ),
            Positioned(
              top: top,
              right: AppMetrics.gapXs.r,
              child: IgnorePointer(
                child: AppPanda(asset: pandaAsset!, size: imageSize),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _wrap(Widget tile) {
    // Windows 无障碍桥：相邻 Tooltip 的语义节点会并成一个，第二个气泡变成孤儿
    //（flutter/flutter#197194）。容器必须是 **Tooltip 的父级**，才能把气泡的
    // traversalChild 关在自己这棵子树里；包在 Tooltip 里面是无效的。
    if (tooltip == null) return Semantics(container: true, child: tile);
    return Semantics(
      container: true,
      child: Tooltip(message: tooltip!, child: tile),
    );
  }
}
