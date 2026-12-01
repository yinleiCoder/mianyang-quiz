// 快捷键指南里的一行：左侧动作名（+ 说明），右侧键帽。
//
// 版式对着参考软件的「快捷键指南」：动作在左、键位在右。
// 说明文字只在真的需要解释时才有（如「判定后同一键继续」），不做成每行都有的噪音。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class ShortcutRow extends StatelessWidget {
  const ShortcutRow({super.key, required this.entry});

  final ShortcutEntry entry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final note = entry.note;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppMetrics.gapLg.r,
        vertical: AppMetrics.gapMd.r,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body(context)
                      .copyWith(color: scheme.onSurface),
                ),
                if (note != null) ...[
                  SizedBox(height: AppMetrics.gapXs.r),
                  Text(
                    note,
                    maxLines: 2,
                    style: AppTextStyles.caption(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: AppMetrics.gapMd.r),
          ShortcutKeys(hint: entry.keys),
        ],
      ),
    );
  }
}
