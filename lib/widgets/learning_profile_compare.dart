// 我 vs 同学：一张雷达叠两条线 + 逐轴差值。
//
// 两人各自带画像标签（buildProfilePersona，与首页/网页同一套规则）；
// 逐轴差值表在 learning_profile_delta_table.dart（本文件守住 200 行上限）。
//
// 只负责展示：取数、选人在 learning_profile_controller，
// 逐轴匹配在 utils/profile_compare，差值表在 delta table。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/duo_card.dart';
import 'package:mianyang_quiz/widgets/duo_chip.dart';
import 'package:mianyang_quiz/widgets/learning_profile_delta_table.dart';
import 'package:mianyang_quiz/widgets/learning_profile_radar.dart';

class LearningProfileCompare extends StatelessWidget {
  const LearningProfileCompare({
    super.key,
    required this.mine,
    required this.other,
  });

  final LearningProfile mine;
  final LearningProfile other;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
      height: 1.5,
    );
    final otherName = other.student.name.isEmpty ? '同学' : other.student.name;
    final myPersona = buildProfilePersona(mine.axes);
    final otherPersona = buildProfilePersona(other.axes);
    final deltas = compareProfileAxes(mine.axes, other.axes);
    final summary = summarizeProfileComparison(deltas);

    return DuoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.compare_arrows_rounded, size: 20.r, color: scheme.primary),
              SizedBox(width: AppMetrics.gapSm.r),
              Expanded(
                child: Text(
                  '我 vs $otherName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: AppMetrics.gapXs.r),
          Wrap(
            spacing: 6.r,
            runSpacing: 6.r,
            children: [
              DuoChip(
                label: '我 · ${myPersona.label}',
                tone: DuoChipTone.brand,
                dense: true,
              ),
              DuoChip(label: '$otherName · ${otherPersona.label}', dense: true),
            ],
          ),
          SizedBox(height: AppMetrics.gapMd.r),
          LearningProfileRadar(
            axes: mine.axes,
            compareAxes: other.axes,
            primaryLabel: '我',
            compareLabel: otherName,
          ),
          SizedBox(height: AppMetrics.gapMd.r),
          if (summary.comparable > 0)
            Text(
              '${summary.comparable} 项可比：我领先 ${summary.ahead} 项、'
              '落后 ${summary.behind} 项、持平 ${summary.tied} 项',
              style: theme.textTheme.bodySmall,
            ),
          SizedBox(height: AppMetrics.gapSm.r),
          LearningProfileDeltaTable(deltas: deltas, theirName: otherName),
          SizedBox(height: AppMetrics.gapMd.r),
          Text('我：${buildProfileSummary(mine.axes, myPersona)}', style: muted),
          SizedBox(height: AppMetrics.gapXs.r),
          Text(
            '$otherName：${buildProfileSummary(other.axes, otherPersona)}',
            style: muted,
          ),
        ],
      ),
    );
  }
}
