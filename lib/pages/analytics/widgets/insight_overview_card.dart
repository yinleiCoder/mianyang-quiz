// 学情洞察总览：总掌握度 + 已练/题库总量 + 覆盖率。
//
// 掌握度是 BKT 加权值；样本不足时明确写"样本不足"，不把全局先验当成结论。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class InsightOverviewCard extends StatelessWidget {
  const InsightOverviewCard({
    super.key,
    required this.scope,
    required this.overall,
  });

  final InsightScope scope;
  final InsightOverall overall;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mastery = overall.mastery;
    final coverage = overall.coverage;

    return DuoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  scope.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                masteryPercent(mastery),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SizedBox(height: AppMetrics.gapSm.r),
          DuoProgressBar(value: mastery ?? 0, showLabel: false),
          SizedBox(height: AppMetrics.gapXs.r),
          Text(
            '${masteryLabel(mastery)} · 已练 ${overall.attemptedItems}/${overall.totalItems} 题'
            '${coverage == null ? '' : ' · 覆盖率 ${(coverage * 100).round()}%'}',
            style: AppTextStyles.caption(context).copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (overall.insufficient) ...[
            SizedBox(height: AppMetrics.gapXs.r),
            Text(
              '样本不足 5 次作答，当前数字主要来自全局先验；多练几题再看。',
              style: AppTextStyles.caption(context).copyWith(color: scheme.tertiary),
            ),
          ],
          if (overall.totalItems == 0) ...[
            SizedBox(height: AppMetrics.gapXs.r),
            Text(
              '这个范围下还没有已发布的题目，换一个科目节点或知识点试试。',
              style: AppTextStyles.caption(context).copyWith(color: scheme.tertiary),
            ),
          ],
        ],
      ),
    );
  }
}
