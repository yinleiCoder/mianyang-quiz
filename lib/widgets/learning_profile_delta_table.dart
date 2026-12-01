// 学习画像的逐轴差值表（我 vs 同学）。
//
// 从 learning_profile_compare.dart 拆出来：那边已经 200 行上限，
// 而这张表自己就是一个完整的小组件（表头 + 六行 + 正负号格式）。
//
// 差值为正用 success 色、为负用 error 色、相等/样本不足用次要文字。
// 任一轴样本不足显示「—」，不参与「领先/落后」的统计。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';

class LearningProfileDeltaTable extends StatelessWidget {
  const LearningProfileDeltaTable({
    super.key,
    required this.deltas,
    required this.theirName,
  });

  final List<ProfileAxisDelta> deltas;
  final String theirName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(theirName: theirName),
        for (final delta in deltas) _Row(delta: delta),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.theirName});

  final String theirName;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: AppMetrics.gapXs.r),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('指标', style: style)),
          Expanded(
            flex: 2,
            child: Text('我', textAlign: TextAlign.right, style: style),
          ),
          Expanded(
            flex: 3,
            child: Text(
              theirName,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text('差值', textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.delta});

  final ProfileAxisDelta delta;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final body = Theme.of(context).textTheme.bodySmall;
    final value = delta.delta;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppMetrics.gapXs.r),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text(delta.label, style: body)),
          Expanded(
            flex: 2,
            child: Text(
              _score(delta.mine),
              textAlign: TextAlign.right,
              style: body?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              _score(delta.other),
              textAlign: TextAlign.right,
              style: body,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _deltaText(value),
              textAlign: TextAlign.right,
              style: body?.copyWith(
                fontWeight: FontWeight.w700,
                color: value == null
                    ? scheme.onSurfaceVariant
                    : value > 0
                    ? context.semantic.success
                    : value < 0
                    ? scheme.error
                    : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _score(double? value) => value == null ? '—' : '${value.round()}';

  String _deltaText(double? value) {
    if (value == null) return '—';
    final rounded = value.round();
    return rounded > 0 ? '+$rounded' : '$rounded';
  }
}
