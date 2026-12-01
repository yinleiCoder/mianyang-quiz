// 工作台顶部：**云端签到月历** + 连续签到/统计。
//
// 2026-11-30 口径变更：签到不再"进入软件就算"，而是完成练习后点「Peng 一下」；
// 首页的练习热力图换成可左右滑月的签到月历（用户确认替换，不并存）。
// 数据存云端（0107/0150）；连续天数优先读 CheckinStore，取不到时按 0 处理。
//
// 「你好，xxx」已移到 AppBar（用户 2026-11-30 要求），这里不再画问候语。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/pages/home/widgets/checkin_calendar.dart';
import 'package:mianyang_quiz/pages/home/widgets/checkin_facts.dart';
import 'package:mianyang_quiz/pages/home/widgets/checkin_showcase.dart';
import 'package:mianyang_quiz/pages/home/widgets/streak_flame.dart';
import 'package:provider/provider.dart';

class StreakHeader extends StatelessWidget {
  const StreakHeader({super.key});

  /// 并排所需的最小内容宽度：低于它时月历铺满整行、统计堆叠。
  static const double _minWidthForRow = 900;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<CheckinStore>();
    final calendar = store.calendarFor(DateTime.now());
    final streak = calendar?.streakDays ?? store.streakDays;
    final goal = store.dailyGoal;
    final totalDays = calendar?.totalDays ?? store.data?.totalDays ?? 0;
    final todayAnswers = calendar?.todayAnswers ?? store.todayAnswers;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _minWidthForRow;
        // 2026-11-30（第二轮用户口径）：大屏下月历占 3/7，剩下的 4/7 归签到信息。
        // 月历下方的「点箭头或左右滑动…」提示已按同一轮要求删除——翻月按钮的
        // 上下箭头本身就写在月份行里，不必再占一行解释。
        final calendarWidth = wide
            ? constraints.maxWidth * 3 / 7
            : constraints.maxWidth;
        const calendarView = CheckinMonthPager(
          key: ValueKey('checkin-calendar'),
        );

        // 宽屏右列：标题 → 统计卡 → 签到展览。
        // 2026-12-01 用户口径：展览动画要落在「累计签到 / 今日目标 / 今日学习」
        // 这一排的**正下方**（此前夹在标题与统计卡之间）。Expanded 装展览，
        // 因此外层不能再是 IntrinsicHeight（弹性 Lottie 在 intrinsic 测量里会拿到
        // 无约束高度），改成与月历同高的固定 300。
        final stats = Column(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StreakTitle(streak: streak),
            SizedBox(height: AppMetrics.gapSm.r),
            CheckinFacts(
              totalDays: totalDays,
              goal: goal,
              todayAnswers: todayAnswers,
            ),
            SizedBox(height: AppMetrics.gapSm.r),
            const Expanded(child: CheckinShowcase()),
          ],
        );

        if (!wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StreakTitle(streak: streak),
              const SizedBox(height: AppMetrics.gapMd),
              CheckinFacts(
                totalDays: totalDays,
                goal: goal,
                todayAnswers: todayAnswers,
              ),
              const SizedBox(height: AppMetrics.gapLg),
              SizedBox(width: calendarWidth, child: calendarView),
            ],
          );
        }
        // 两栏等高：与 CheckinMonthPager 的固定高度保持一致（300）。
        return SizedBox(
          height: 300.r,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: calendarWidth, child: calendarView),
              SizedBox(width: AppMetrics.gapXl.r),
              Expanded(child: stats),
            ],
          ),
        );
      },
    );
  }
}

/// 🔥 连续签到 N 天（没签到过时是鼓励语）。火苗数量随连续天数增加（最多 3 个）。
class _StreakTitle extends StatelessWidget {
  const _StreakTitle({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final active = streak > 0;

    return Row(
      children: [
        StreakFlame(streak: streak),
        const SizedBox(width: AppMetrics.gapMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                active ? '连续签到 $streak 天' : '完成练习后签到',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                active ? '完成一次练习就能签到，保持连续别断了' : '完成一次练习后点 Peng 签到',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
