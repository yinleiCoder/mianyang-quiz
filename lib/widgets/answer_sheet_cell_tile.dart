// 答题卡里的一格：40×40 圆角矩形 + 题号，点击跳题。
//
// 从 answer_sheet_grid.dart 拆出来（2026-12 性能优化）：答题卡现在会缓存
// 状态未变的格子实例，主文件只放分组、列表与缓存；格子自身的五种状态配色
// 单独一个文件，两边都不超过行数上限。
//
// 不负责：状态怎么算（在 answer_sheet_data.dart / 各自的 AnswerSheet）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/answer_sheet_data.dart';

class AnswerSheetCellTile extends StatelessWidget {
  const AnswerSheetCellTile({
    super.key,
    required this.number,
    required this.state,
    required this.onTap,
  });

  /// 显示给用户的题号（从 1 开始）。
  final int number;

  final AnswerSheetCellState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final semantic = context.semantic;
    // 格子的形状：**圆角矩形（12），不是圆**。
    // 40×40 的正方形配 radiusChip(999) 会像一排"灯泡"，且与全站圆角不成体系。
    final radius = BorderRadius.circular(AppMetrics.radiusCard.r);
    final (background, foreground, border) = switch (state) {
      AnswerSheetCellState.current => (
        scheme.primary,
        scheme.onPrimary,
        scheme.primary,
      ),
      AnswerSheetCellState.correct => (
        semantic.successContainer,
        semantic.onSuccessContainer,
        semantic.success,
      ),
      AnswerSheetCellState.wrong => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        scheme.error,
      ),
      AnswerSheetCellState.answered => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        scheme.primary,
      ),
      AnswerSheetCellState.untouched => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        scheme.outlineVariant,
      ),
    };

    return Semantics(
      button: true,
      label: '第 $number 题',
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          width: 40.r,
          height: 40.r,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            border: Border.all(color: border),
            borderRadius: radius,
          ),
          child: Text(
            '$number',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}
