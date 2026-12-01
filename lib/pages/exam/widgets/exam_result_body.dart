// 成绩单主体（从 exam_result_page.dart 拆出，2026-12-01）。
//
// 拆出来的直接原因：原页面恰好 200 行（架构检查红线），要在顶部加「考试结束」奖杯
// 动画就必须先把主体挪出去。页面只留取数/三态，这里只管怎么画。
//
// 奖杯只播一次：成绩是拿来读的，动画是入场提示，不该一直循环抢注意力。

import 'package:go_router/go_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_result_footer.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_result_summary.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_review_card.dart';

class ExamResultBody extends StatelessWidget {
  const ExamResultBody({
    super.key,
    required this.snapshot,
    this.stats = const {},
  });

  final ExamSnapshot snapshot;

  /// 逐题作答统计（paper_items.id → 统计）。没出分或取不到时是空表。
  final Map<String, QuestionStat> stats;

  @override
  Widget build(BuildContext context) {
    final attempt = snapshot.attempt;
    final paper = snapshot.paper;
    final finalScore = attempt.statusValue.isFinal;
    // 交卷后服务端就下发客观题答案（0106），顶层简答题仍等阅卷；
    // 所以"是否显示答案"不再等于"是否已出分"。
    final revealed =
        finalScore ||
        attempt.statusValue == ExamStatus.submitted ||
        attempt.statusValue == ExamStatus.grading;
    final answers = snapshot.answersByItem;
    final items = paper.items;

    // 头部（奖杯/成绩卡/入口/说明）固定为第 0 项；逐题改走 ListView.builder，
    // 100 题的卷子不再一帧构 100 个 QuestionView / 100 个动画控制器。
    // 限宽 1000：640 在桌面上太窄（用户 2026-10-24）。
    final header = MaxWidthBox(
      maxWidth: 1000,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 2026-12-01 用户要求：考试结束用 考试结束.json（奖杯，一次）。
          Center(
            child: AppLottie(
              key: const ValueKey('lottie-exam-result'),
              asset: AppAnimations.examEnd,
              height: 120.r,
              repeat: false,
            ),
          ),
          SizedBox(height: AppMetrics.gapMd.r),
          // 成绩卡的入场与逐题卡的入场仍走 FadeSlideIn。
          FadeSlideIn(
            child: ExamResultSummary(attempt: attempt, title: paper.title),
          ),
          SizedBox(height: AppMetrics.gapMd.r),
          DuoButton(
            label: '查看成绩排行',
            variant: DuoButtonVariant.outline,
            icon: Icons.emoji_events_outlined,
            onPressed: () => context.push(
              AppRoutes.paperLeaderboardOf(attempt.paperId),
              extra: paper.title,
            ),
          ),
          SizedBox(height: AppMetrics.gapSm.r),
          // 只在已出分时给入口（否则服务端拒：选项分布 + 答案 = 答案本身）
          if (finalScore)
            DuoButton(
              label: '试题分析',
              variant: DuoButtonVariant.outline,
              icon: Icons.bar_chart_outlined,
              onPressed: () => context.push(
                AppRoutes.paperAnalysisOf(attempt.paperId),
                extra: paper.title,
              ),
            ),
          SizedBox(height: AppMetrics.gapXl.r),
          Text(
            finalScore ? '逐题得分' : (revealed ? '逐题复盘' : '逐题作答'),
            style: AppTextStyles.sectionTitle(context),
          ),
          SizedBox(height: AppMetrics.gapXs.r),
          Text(
            finalScore
                ? '已经出分，题目下方给出标准答案'
                : revealed
                ? '客观题标准答案已给出；简答题等老师阅卷后显示'
                : '老师判完卷后，这里会显示每一题的得分与标准答案',
            style: AppTextStyles.caption(context).copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: AppMetrics.gapMd.r),
        ],
      ),
    );

    return ListView.builder(
      padding: const EdgeInsets.all(AppMetrics.pagePadding),
      itemCount: items.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) return header;
        if (index == items.length + 1) {
          return MaxWidthBox(
            maxWidth: 1000,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: AppMetrics.gapXl.r),
                ExamResultFooter(attempt: attempt, paper: paper),
              ],
            ),
          );
        }
        final i = index - 1;
        return MaxWidthBox(
          maxWidth: 1000,
          child: Padding(
            padding: EdgeInsets.only(
              top: i == 0 ? 0 : AppMetrics.gapMd.r,
            ),
            child: rowEntrance(
              i,
              ExamReviewCard(
                number: i + 1,
                item: items[i],
                record: answers[items[i].id],
                revealed: revealed,
                stat: stats[items[i].id],
              ),
            ),
          ),
        );
      },
    );
  }
}
