// 键帽：`Enter` / `Ctrl` 这样的小方块，用来在界面上标注快捷键。
//
// 与 tooltip 的分工：tooltip 写"上一题（F4）"给鼠标悬停的人看，
// 键帽是**常驻**的——不悬停也看得见，才知道有快捷键可用。
//
// 颜色默认取中性容器色；放进主色按钮里时传 [color]（按钮自己的前景色），
// 透明底 + 半透明描边才能在半透明底上也有对比度。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

class ShortcutKeys extends StatelessWidget {
  const ShortcutKeys({
    super.key,
    required this.hint,
    this.color,
    this.dense = false,
  });

  /// 与 `AppShortcuts.*Hint` 同口径，如 `Ctrl+Z` / `Enter`。
  final String hint;

  /// 前景色；为 null 时用主题的 onSurfaceVariant。
  ///
  /// **主色按钮里必须传 onPrimary**：默认的中性色压在 primary 上几乎看不见。
  final Color? color;

  /// 紧凑档：按钮内部、答题卡图例用。
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = color ?? scheme.onSurfaceVariant;
    final background = color == null
        ? scheme.surfaceContainerHighest
        : color!.withValues(alpha: 0.16);
    final border = color == null
        ? scheme.outlineVariant
        : color!.withValues(alpha: 0.45);

    final keys = AppShortcuts.keysOf(hint);
    return Semantics(
      label: '快捷键 $hint',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, key) in keys.indexed) ...[
            if (index > 0) SizedBox(width: (dense ? 3 : 4).r),
            _KeyCap(
              label: key,
              foreground: foreground,
              background: background,
              border: border,
              dense: dense,
            ),
          ],
        ],
      ),
    );
  }
}

/// 单个键帽。私有：外部只该按 [ShortcutKeys] 给的一整串键位画。
class _KeyCap extends StatelessWidget {
  const _KeyCap({
    required this.label,
    required this.foreground,
    required this.background,
    required this.border,
    required this.dense,
  });

  final String label;
  final Color foreground;
  final Color background;
  final Color border;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      // 最小宽度让 `F4` 这类两字符键与 `Ctrl` 的键帽并排时不显得忽宽忽窄
      constraints: BoxConstraints(minWidth: (dense ? 20 : 26).r),
      padding: EdgeInsets.symmetric(
        horizontal: (dense ? 4 : 6).r,
        vertical: (dense ? 1 : 2).r,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppMetrics.radiusExtraSmall.r),
        border: Border.all(color: border, width: AppMetrics.hairline),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: (dense ? 10 : 11).sp,
          fontWeight: FontWeight.w700,
          color: foreground,
          height: 1.2,
        ),
      ),
    );
  }
}
