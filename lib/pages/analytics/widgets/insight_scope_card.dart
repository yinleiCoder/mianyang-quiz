// 学情洞察的筛选卡：与「开始练习」同一套科目级联 + 知识点下拉。
//
// 复用上提到 widgets/ 的 NodeTagFields，保证两处筛选口径一致。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class InsightScopeCard extends StatelessWidget {
  const InsightScopeCard({
    super.key,
    required this.nodes,
    required this.tags,
    required this.nodeId,
    required this.tagId,
    required this.onNodeChanged,
    required this.onTagChanged,
  });

  final List<SubjectNode> nodes;
  final List<QuestionTag> tags;
  final String? nodeId;
  final String? tagId;
  final ValueChanged<String?> onNodeChanged;
  final ValueChanged<String?> onTagChanged;

  @override
  Widget build(BuildContext context) {
    return DuoCard(
      padding: EdgeInsets.all(AppMetrics.gapLg.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '选择要看的范围',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: AppMetrics.gapXs.r),
          Text(
            '选中一个节点就包含它下面的全部；题目总数按这个子树统计。',
            style: AppTextStyles.caption(context).copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: AppMetrics.gapLg.r),
          NodeTagFields(
            nodes: nodes,
            tags: tags,
            selectedNodeId: nodeId,
            selectedTagId: tagId,
            onNodeChanged: onNodeChanged,
            onTagChanged: onTagChanged,
          ),
        ],
      ),
    );
  }
}
