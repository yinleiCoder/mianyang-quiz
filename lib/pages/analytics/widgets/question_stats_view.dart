// 试题分析页的结果区（从 paper_analysis_page.dart 拆出，守住 200 行上限）。
//
// 一题一张可折叠卡片；空作答时给一张说明卡，不显示"全部 0%"。
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/question_stat_card.dart';

class QuestionStatsView extends StatelessWidget {
  const QuestionStatsView({super.key, required this.stats});

  final PaperQuestionStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: EdgeInsets.all(AppMetrics.pagePadding.r),
      children: [
        Text(
          [
            '本次考试 ${stats.totals.attempts} 人参与',
            if (stats.totals.ungraded > 0) '其中 ${stats.totals.ungraded} 人待阅卷',
            if (stats.totals.otherVersionSkipped > 0)
              '另有 ${stats.totals.otherVersionSkipped} 场考的是旧版卷面',
          ].join(' · '),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: AppMetrics.gapMd.r),
        if (stats.items.isEmpty)
          DuoCard(
            child: Text(
              '这份卷子还没有可统计的作答。',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final (i, item) in stats.items.indexed) ...[
            FadeSlideIn(
              order: i,
              child: QuestionStatCard(
                stat: item,
                // 题型中文名的唯一出处是 values/qtype_meta.dart；
                // 认不出的取值落到「未知题型」而不是崩（题库加新题型时旧客户端照常显示）
                qtypeLabel: questionTypeFrom(item.qtype).label,
              ),
            ),
            SizedBox(height: AppMetrics.gapSm.r),
          ],
      ],
    );
  }
}
