// 练习方式：子模式 + 题量。
//
// 2026-11-30：打乱选项 / 练题音效 / 答对后自动跳转三项移入设置页，
// 这里只保留"这一次怎么练"的东西——用户选条件的注意力不该被偏好开关分走。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/compose/widgets/limit_slider.dart';

class ComposeOptions extends StatelessWidget {
  const ComposeOptions({
    super.key,
    required this.mode,
    required this.limit,
    required this.onModeChanged,
    required this.onLimitChanged,
  });

  final PracticeMode mode;
  final int limit;
  final ValueChanged<PracticeMode> onModeChanged;
  final ValueChanged<int> onLimitChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DuoCard(
      padding: const EdgeInsets.all(AppMetrics.gapLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final value in PracticeMode.values) ...[
            _ModeOption(
              mode: value,
              selected: value == mode,
              onTap: () => onModeChanged(value),
            ),
            if (value != PracticeMode.values.last)
              const SizedBox(height: AppMetrics.gapSm),
          ],
          Divider(height: AppMetrics.gapXl * 2, color: theme.colorScheme.outlineVariant),
          LimitSlider(limit: limit, onChanged: onLimitChanged),
        ],
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final PracticeMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppMetrics.radiusButton.r),
      child: Container(
        padding: const EdgeInsets.all(AppMetrics.gapMd),
        decoration: BoxDecoration(
          // 未选中时不填色（沿用卡片底色），不写死颜色
          color: selected ? scheme.primaryContainer : null,
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(AppMetrics.radiusButton.r),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 20.r,
              color: selected ? scheme.primary : scheme.outline,
            ),
            const SizedBox(width: AppMetrics.gapMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mode.label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    mode.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
