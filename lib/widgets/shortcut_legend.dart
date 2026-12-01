// 快捷键图例：`[F4] 上一题   [F5] 下一题   [Enter] 作答`。
//
// 答题卡底部用它。只排"这张卡上确实可用"的组合——考试没有单题提交，
// 所以考试传进来的条目里没有 Enter（见 exam_answer_sheet.dart）。
//
// 条目用记录类型传（键位提示 + 动作名），不引入第三种模型：
// 它只活在这一次渲染里，没有 id、也不会被存下来。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

import 'shortcut_keys.dart';

class ShortcutLegend extends StatelessWidget {
  const ShortcutLegend({super.key, required this.items});

  /// 一条 = 键位提示（`AppShortcuts.*Hint`）+ 动作名。
  final List<({String keys, String label})> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = AppTextStyles.caption(context)
        .copyWith(color: scheme.onSurfaceVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 2026-12-01 用户口径：不要用分割线把快捷键图例和上方内容切开
        Text('键盘快捷键', style: muted),
        SizedBox(height: AppMetrics.gapSm.r),
        Wrap(
          spacing: AppMetrics.gapLg.r,
          runSpacing: AppMetrics.gapSm.r,
          children: [
            for (final item in items)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShortcutKeys(hint: item.keys, dense: true),
                  SizedBox(width: AppMetrics.gapXs.r),
                  Text(item.label, style: muted),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
