// 答题卡：按题型分组，一格一道题，点击跳题。
//
// 练习与考试都要它，两边的差别**只有格子有哪些状态**（练习判过对错，考试在交卷前
// 谁都不知道对错）。所以格子的状态由调用方算好喂进来——这正是 ui/core 的规矩：
// 只收数据与回调，不认识 runner、sessionId、仓储。数据形状与分组口径见
// answer_sheet_data.dart。
//
// 2026-12 性能优化：格子按「题号 + 状态」缓存 Widget 实例，状态没变的格子复用
// 同一份实例（官方 best-practices：传稳定的 child 实例，框架遇到同一实例就直接
// 跳过这棵子树的 build）。100 题答题卡在练习页每次作答都会重建，原先每次重建
// 100 个格子；现在只重建当前题与刚判定的那一格。主题/尺寸变化时清空缓存。
// 说明：也实测过把格子改成 SliverGrid 懒构建，Windows profile 下首建
// 21.6ms → 23.4~25.2ms、重建 3.4ms → 4.9ms，反而更慢（100 格 Wrap 本身很便宜，
// sliver 的布局开销更大），所以保留 ListView + Wrap，只做实例复用。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/answer_sheet_cell_tile.dart';
import 'package:mianyang_quiz/widgets/answer_sheet_data.dart';

class AnswerSheetGrid extends StatefulWidget {
  const AnswerSheetGrid({
    super.key,
    required this.groups,
    required this.onJump,
    required this.typeLabel,
    this.summary,
    this.legend,
  });

  final List<AnswerSheetGroup> groups;

  /// 点了某一格。参数是**题目下标**（0 起），不是显示出来的题号。
  final ValueChanged<int> onJump;

  /// 线格式题型 → 中文组名（core 不引 feature 的映射表，由调用方给）。
  final String Function(String qtypeWire) typeLabel;

  /// 「已作答 3/20」那一行；不传就不显示（考试用它，练习也用）。
  final String? summary;

  /// 卡片顶部的快捷键图例。**放在顶部而不是底部**：题量上百时答题卡要滚很久，
  /// 底部的提示等于不存在。
  final Widget? legend;

  @override
  State<AnswerSheetGrid> createState() => _AnswerSheetGridState();
}

class _AnswerSheetGridState extends State<AnswerSheetGrid> {
  final Map<int, ({AnswerSheetCellState state, Widget widget})> _cells = {};
  final Map<int, VoidCallback> _taps = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 主题/文字缩放等继承数据变了：格子颜色与尺寸要重算，不能复用旧实例。
    _cells.clear();
  }

  @override
  void didUpdateWidget(covariant AnswerSheetGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groups.length != widget.groups.length) _cells.clear();
  }

  VoidCallback _tapFor(int index) => _taps.putIfAbsent(
    index,
    // 闭包只建一次，读的始终是最新的 widget.onJump。
    () =>
        () => widget.onJump(index),
  );

  Widget _cellFor(AnswerSheetCell cell) {
    final cached = _cells[cell.index];
    if (cached != null && cached.state == cell.state) return cached.widget;
    final tile = AnswerSheetCellTile(
      number: cell.index + 1,
      state: cell.state,
      onTap: _tapFor(cell.index),
    );
    _cells[cell.index] = (state: cell.state, widget: tile);
    return tile;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppMetrics.pagePadding),
      children: [
        Text(
          '答题卡',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (widget.summary != null)
          Text(
            widget.summary!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (widget.legend != null) ...[
          const SizedBox(height: AppMetrics.gapMd),
          widget.legend!,
        ],
        for (final group in widget.groups) ...[
          const SizedBox(height: AppMetrics.gapLg),
          _GroupHeader(
            label: widget.typeLabel(group.label),
            count: group.cells.length,
          ),
          const SizedBox(height: AppMetrics.gapSm),
          Wrap(
            spacing: AppMetrics.gapSm.r,
            runSpacing: AppMetrics.gapSm.r,
            children: [for (final cell in group.cells) _cellFor(cell)],
          ),
        ],
      ],
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: AppMetrics.gapXs),
        Text(
          '$count 题',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
