// 首页数据区的 sliver 列表（2026-12-01 首页改用 CustomScrollView）。
//
// **刻意继续一次性构建数据块**：StreakHeader / 学习画像 / 平台规模都在
// SliverToBoxAdapter 里，而不是拆成 SliverList 的回收项。
// 原 home_page.dart 的注释解释过原因：ListView 回收后滚回来会重建，
// 月份选择、学习画像、平台规模会重新取数，入场动画也重播一遍。
// SliverToBoxAdapter 的元素常驻（只是滚出视口时不布局），所以行为与原来一致。
//
// 只有 HomeActions 用了 SliverGrid：它是 6 个无状态入口，回收/重建没有代价。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/home/widgets/active_session_card.dart';
import 'package:mianyang_quiz/pages/home/widgets/forgetting_curve_card.dart';
import 'package:mianyang_quiz/pages/home/widgets/home_actions.dart';
import 'package:mianyang_quiz/pages/home/widgets/learning_profile_section.dart';
import 'package:mianyang_quiz/pages/home/widgets/platform_scale_section.dart';
import 'package:mianyang_quiz/pages/home/widgets/science_note.dart';
import 'package:mianyang_quiz/pages/home/widgets/stat_grid.dart';
import 'package:mianyang_quiz/pages/home/widgets/streak_header.dart';

class HomeDashboardSlivers extends StatelessWidget {
  const HomeDashboardSlivers({
    super.key,
    required this.dashboard,
    required this.isStudent,
  });

  final PracticeDashboard dashboard;
  final bool isStudent;

  @override
  Widget build(BuildContext context) {
    final active = dashboard.activeSession;
    final pagePadding = AppMetrics.pagePadding.r;
    final gapXl = AppMetrics.gapXl.r;

    return SliverMainAxisGroup(
      slivers: [
        // 签到月历 + 「继续练习」护栏卡（有进行中的会话才出现）。
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            pagePadding,
            pagePadding,
            pagePadding,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FadeSlideIn(child: StreakHeader()),
                if (active != null) ...[
                  SizedBox(height: AppMetrics.gapLg.r),
                  FadeSlideIn(
                    order: 1,
                    child: ActiveSessionCard(session: active),
                  ),
                ],
              ],
            ),
          ),
        ),
        // 入口宫格：先给动作，再给数据（新用户首页的统计全是 0）。
        SliverPadding(
          padding: EdgeInsets.fromLTRB(pagePadding, gapXl, pagePadding, 0),
          sliver: const HomeActions(),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(pagePadding, gapXl, pagePadding, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(order: 3, child: StatGrid(dashboard: dashboard)),
                SizedBox(height: gapXl),
                // 2026-12-01 用户口径：平台规模排在学习画像**前面**。
                const FadeSlideIn(order: 4, child: PlatformScaleSection()),
                // 学习画像只对学生显示；组件内部自己兜底加载失败，不拖累其他区块。
                if (isStudent) ...[
                  SizedBox(height: gapXl),
                  const FadeSlideIn(order: 5, child: LearningProfileSection()),
                ],
                SizedBox(height: gapXl),
                // 与上面那张是同一个话题的两面：**练了多少** vs **记得多牢**。
                const FadeSlideIn(
                  order: 5,
                  child: SectionHeader(
                    title: '遗忘曲线',
                    subtitle: '你自己的保持率 vs 艾宾浩斯理论曲线',
                  ),
                ),
                FadeSlideIn(
                  order: 6,
                  child: DuoCard(
                    padding: EdgeInsets.fromLTRB(
                      AppMetrics.gapMd.r,
                      AppMetrics.gapLg.r,
                      AppMetrics.gapLg.r,
                      AppMetrics.gapMd.r,
                    ),
                    child: ForgettingCurveCard(
                      buckets: dashboard.forgettingCurve,
                    ),
                  ),
                ),
                // 四张原理卡放在首页最下方（2026-11-30 用户口径）：
                // 先给动作与数据，想看"为什么这样抽题"再往下翻。
                SizedBox(height: gapXl),
                const FadeSlideIn(order: 6, child: ScienceNote()),
              ],
            ),
          ),
        ),
        // 底部安全区（首页不再套 SafeArea，由 sliver 自己留）。
        SliverToBoxAdapter(
          child: SizedBox(
            height: MediaQuery.paddingOf(context).bottom + pagePadding,
          ),
        ),
      ],
    );
  }
}
