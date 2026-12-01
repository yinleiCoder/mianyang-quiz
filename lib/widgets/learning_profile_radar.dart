// 六轴学习画像雷达图（fl_chart）。
//
// 只由 learning_profile_view.dart / learning_profile_compare.dart 在“六轴齐全/半画像”
// 时渲染；数据不足时由外层显示“成长中”，不画一个缺角的形状。
// 颜色全部走主题色，深浅色自动适配。
//
// compareAxes 非空时叠第二条（我 vs 同学）：两条线用 primary / tertiary 区分，
// 图下方自带图例。**按 key 匹配第二个人的分数**，不按下标——下标匹配在缺轴时会静默错位。

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/values/values.dart';

const double _chartHeight = 240;

class LearningProfileRadar extends StatelessWidget {
  const LearningProfileRadar({
    super.key,
    required this.axes,
    this.compareAxes,
    this.primaryLabel = '我',
    this.compareLabel = '同学',
  });

  final List<LearningProfileAxis> axes;
  final List<LearningProfileAxis>? compareAxes;
  final String primaryLabel;
  final String compareLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final labels = axes.map((axis) => axis.label).toList();
    final compare = compareAxes;
    final compareByKey = compare == null
        ? const <String, LearningProfileAxis>{}
        : {for (final axis in compare) axis.key: axis};

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _chartHeight.r,
          child: RadarChart(
            RadarChartData(
              dataSets: [
                _dataset(
                  axes.map((axis) => axis.score ?? 0.0).toList(),
                  color: scheme.primary,
                  fillAlpha: 0.20,
                  entryRadius: 3,
                ),
                if (compare != null)
                  _dataset(
                    axes
                        .map((axis) => compareByKey[axis.key]?.score ?? 0.0)
                        .toList(),
                    color: scheme.tertiary,
                    fillAlpha: 0.12,
                    entryRadius: 2,
                  ),
              ],
              getTitle: (index, angle) => RadarChartTitle(text: labels[index]),
              titleTextStyle: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              titlePositionPercentageOffset: 0.12,
              tickCount: 4,
              ticksTextStyle: const TextStyle(
                color: Colors.transparent,
                fontSize: 0,
              ),
              tickBorderData: BorderSide(
                color: scheme.outlineVariant,
                width: 1,
              ),
              gridBorderData: BorderSide(
                color: scheme.outlineVariant,
                width: 1,
              ),
              radarBorderData: BorderSide(
                color: scheme.outlineVariant,
                width: 1,
              ),
              radarShape: RadarShape.polygon,
              isMinValueAtCenter: true,
            ),
          ),
        ),
        if (compare != null) ...[
          SizedBox(height: AppMetrics.gapSm.r),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppMetrics.gapMd.r,
            runSpacing: AppMetrics.gapXs.r,
            children: [
              _LegendDot(color: scheme.primary, label: primaryLabel),
              _LegendDot(color: scheme.tertiary, label: compareLabel),
            ],
          ),
        ],
      ],
    );
  }

  RadarDataSet _dataset(
    List<double> values, {
    required Color color,
    required double fillAlpha,
    required double entryRadius,
  }) {
    return RadarDataSet(
      dataEntries: values.map((value) => RadarEntry(value: value)).toList(),
      fillColor: color.withValues(alpha: fillAlpha),
      borderColor: color,
      borderWidth: 2,
      entryRadius: entryRadius,
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10.r,
          height: 10.r,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 6.r),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
