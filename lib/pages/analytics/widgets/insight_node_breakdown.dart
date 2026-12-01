// 学情洞察子节点分桶：每个子节点一行掌握度条，点一行下钻到该节点。
//
// 分桶互不重叠（服务端按第一层子节点归并），合计等于总览。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class InsightNodeBreakdown extends StatelessWidget {
  const InsightNodeBreakdown({
    super.key,
    required this.nodes,
    required this.onSelect,
  });

  final List<InsightNode> nodes;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DuoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '按子节点看',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: AppMetrics.gapXs.r),
          if (nodes.isEmpty)
            Text(
              '这个范围下没有可拆分的子节点。',
              style: AppTextStyles.caption(context).copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            for (final node in nodes)
              InkWell(
                onTap: () => onSelect(node.nodeId),
                borderRadius: BorderRadius.circular(AppMetrics.radiusCard.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: AppMetrics.gapSm.r),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              node.nodeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          Text(
                            masteryPercent(node.mastery),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: AppMetrics.gapXs.r),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18.r,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                      SizedBox(height: AppMetrics.gapXs.r),
                      DuoProgressBar(value: node.mastery ?? 0, height: 8),
                      SizedBox(height: AppMetrics.gapXs.r),
                      Text(
                        '已练 ${node.attemptedItems}/${node.totalItems} 题 · '
                        '${masteryLabel(node.mastery)}'
                        '${node.insufficient ? ' · 样本不足' : ''}',
                        style: AppTextStyles.caption(context).copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
