// 刷题页底部条上的辅助动作：图标按钮 + tooltip + 可选计数徽章。
//
// 用 IconButton 而不是 TextButton：用户 2026-12-01 要求与草稿纸按钮一致，
// 图标式、带 tooltip。
//
// 无障碍两个刻意写法：
//   · 整个按钮包 Semantics(container: true)：Windows 无障碍桥的已知问题会让
//     相邻 Tooltip 的语义节点并成一个（flutter/flutter#197194）；
//   · 徽章的计数不再单独建语义节点，而是并进 Tooltip 文案（ExcludeSemantics），
//     Badge 的 Text 会随计数从 0 变 N 动态出现，容易让 AXTree 更新挂着孤儿节点。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

class PracticeIconAction extends StatelessWidget {
  const PracticeIconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// 图标颜色；null 时继承外层 IconTheme（M3 IconButton 默认 onSurfaceVariant，
  /// 反馈条会用 IconTheme 把它换成容器前景色）。
  final Color? color;

  /// 大于 0 时在图标右上角显示计数徽章，并把数量并进 Tooltip。
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasBadge = badgeCount > 0;
    Widget glyph = Icon(icon, size: 22.r);
    if (hasBadge) {
      glyph = ExcludeSemantics(
        child: Badge.count(
          count: badgeCount,
          maxCount: 99,
          backgroundColor: scheme.primary,
          textColor: scheme.onPrimary,
          child: glyph,
        ),
      );
    }
    return Semantics(
      container: true,
      child: IconButton(
        onPressed: onPressed,
        tooltip: hasBadge ? '$tooltip（$badgeCount）' : tooltip,
        color: color,
        icon: glyph,
      ),
    );
  }
}
