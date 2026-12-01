// 学情洞察（2026-11-30 替代「我的处境」）。
//
// 不展示考试成绩排名；按科目/专业/课程/知识点选择范围，用 BKT 算掌握度，
// 并给出子节点分桶与薄弱知识点。题目总数按所选节点子树统计（0075）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/analytics/state/insight_controller.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/insight_node_breakdown.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/insight_overview_card.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/insight_scope_card.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/insight_tag_list.dart';
import 'package:provider/provider.dart';

class MyInsightPage extends StatefulWidget {
  const MyInsightPage({super.key});

  @override
  State<MyInsightPage> createState() => _MyInsightPageState();
}

class _MyInsightPageState extends State<MyInsightPage> {
  late final InsightController _controller;

  @override
  void initState() {
    super.initState();
    _controller = InsightController(
      subjects: context.read<SubjectRepository>(),
      learning: context.read<LearningRepository>(),
    )..load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('学情洞察')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => ListView(
            padding: EdgeInsets.all(AppMetrics.pagePadding.r),
            children: [
              InsightScopeCard(
                nodes: _controller.nodes,
                tags: _controller.tags,
                nodeId: _controller.nodeId,
                tagId: _controller.tagId,
                onNodeChanged: _controller.selectNode,
                onTagChanged: _controller.selectTag,
              ),
              SizedBox(height: AppMetrics.gapMd.r),
              switch (_controller.state) {
                AsyncLoading<LearningInsight>() => Padding(
                  padding: const EdgeInsets.all(AppMetrics.gapLg),
                  child: Center(
                    child: AppLottie(
                      asset: AppAnimations.waiting,
                      width: 120.r,
                      height: 52.r,
                    ),
                  ),
                ),
                AsyncFailure<LearningInsight>(:final error) => ErrorState(
                  message: error.message,
                  onRetry: _controller.reload,
                ),
                AsyncData<LearningInsight>(:final value) =>
                  _InsightBody(
                    insight: value,
                    onSelectNode: _controller.selectNode,
                  ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _InsightBody extends StatelessWidget {
  const _InsightBody({required this.insight, required this.onSelectNode});

  final LearningInsight insight;
  final ValueChanged<String> onSelectNode;

  @override
  Widget build(BuildContext context) {
    final empty = insight.overall.attempts == 0;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InsightOverviewCard(scope: insight.scope, overall: insight.overall),
        SizedBox(height: AppMetrics.gapMd.r),
        if (empty)
          DuoCard(
            child: Text(
              '这个范围下还没有练习记录。先去客户端完成一次练习，掌握度与薄弱点会在这里长出来。',
              style: AppTextStyles.body(context).copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else ...[
          InsightNodeBreakdown(
            nodes: insight.children,
            onSelect: onSelectNode,
          ),
          SizedBox(height: AppMetrics.gapMd.r),
          InsightTagList(tags: insight.tags),
          SizedBox(height: AppMetrics.gapMd.r),
          DuoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '口径说明',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: AppMetrics.gapXs.r),
                for (final caveat in insight.caveats)
                  Padding(
                    padding: EdgeInsets.only(top: AppMetrics.gapXs.r),
                    child: Text(
                      '· $caveat',
                      style: AppTextStyles.caption(context).copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                Text(
                  '· 题目总数按所选科目子树统计（与开始练习口径一致）。',
                  style: AppTextStyles.caption(context).copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
