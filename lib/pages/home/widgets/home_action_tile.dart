// 首页工作台的一格入口（2026-12-01 从整行按钮改成宫格）。
//
// 参考 docs/参考软件效果图/按钮样式带好看的图标.jpg：左边标签、右边彩色插画，
// 白底描边卡片、无阴影。熊猫 SVG 从 values/AppPandas 取，不要在页面里写文件名。
//
// 2026-12-01 第二轮（用户口径）：开始练习 / 参加考试两格的插画放大，
// **允许超出卡片上下边界**。所以插画是 Stack 里的独立 Positioned 子项，
// 不放进 DuoCard 的 ClipRRect（那层会把溢出的部分裁掉）。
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
    required this.pandaAsset,
    required this.onTap,
    this.tooltip,
    this.largeImage = false,
  });

  final String label;

  /// AppPandas 里的某个 SVG 路径。
  final String pandaAsset;

  final VoidCallback onTap;

  /// 长按/悬停提示（快捷方式说明用），为 null 时不包 Tooltip。
  final String? tooltip;

  /// 放大插画（开始练习 / 参加考试）。大图允许超出卡片高度，不被裁剪。
  final bool largeImage;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // 大图时收窄左内边距：窄屏两列下，标签仍要能放下「开始练习」四个字。
    final leftPadding = largeImage ? AppMetrics.gapSm.r : AppMetrics.gapMd.r;

    final tile = LayoutBuilder(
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
                child: AppPanda(asset: pandaAsset, size: imageSize),
              ),
            ),
          ],
        );
      },
    );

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
