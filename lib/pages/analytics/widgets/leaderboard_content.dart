// 成绩榜结果区（从 paper_leaderboard_page.dart 拆出，守住 200 行上限）。
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/leaderboard_headline.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/leaderboard_list.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/my_rank_card.dart';

class LeaderboardContent extends StatelessWidget {
  const LeaderboardContent({super.key, required this.board});

  final PaperLeaderboard board;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.all(AppMetrics.pagePadding.r),
      children: [
        LeaderboardHeadline(board: board),
        SizedBox(height: AppMetrics.gapMd.r),
        MyRankCard(
          viewer: board.viewer,
          stats: board.stats,
          scopeLabel: board.scope.label,
          viewerNote: board.viewerNote,
        ),
        SizedBox(height: AppMetrics.gapMd.r),
        LeaderboardList(board: board),
      ],
    );
  }
}
