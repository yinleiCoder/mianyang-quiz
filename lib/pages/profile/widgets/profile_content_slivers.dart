// 「我的」页头部以下的内容分组（2026-12-01 从 profile_page.dart 拆出）。
//
// 返回 SliverPadding + SliverList：头部是 SliverAppBar，内容必须也是 sliver。
// 各分组本身仍是原来的 GroupedListCard（无状态、无取数），SliverList 的回收没有代价。
//
// 顺序：就读/审核提示 → 学习与成长（仅学生）→ 账号与身份 → 支持与工具 → 安全与退出。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_account_group.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_intro_card.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_learning_group.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_security_group.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_support_group.dart';

class ProfileContentSlivers extends StatelessWidget {
  const ProfileContentSlivers({
    super.key,
    required this.profile,
    required this.requesting,
    required this.onRequestTeacher,
    required this.onSignOut,
  });

  final Profile profile;
  final bool requesting;
  final VoidCallback onRequestTeacher;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final identity = profile.identityValue;
    final pagePadding = AppMetrics.pagePadding.r;
    final gapXl = AppMetrics.gapXl.r;
    // 教师（已通过）没有班级/专业，也没有审核提示；学生与待审核教师显示这张卡。
    final showIntro = identity != Identity.teacher;

    final children = <Widget>[
      if (showIntro) ...[
        ProfileIntroCard(profile: profile),
        SizedBox(height: gapXl),
      ],
      if (identity == Identity.student) ...[
        const SectionHeader(title: '学习与成长'),
        const ProfileLearningGroup(),
        SizedBox(height: gapXl),
      ],
      // 2026-11-30 重排：同组按钮共用一个圆角 border；原理卡与学习计划入口移除，
      // 外观/目标数等偏好统一放进设置页。
      const SectionHeader(title: '账号与身份'),
      ProfileAccountGroup(
        profile: profile,
        requesting: requesting,
        onRequestTeacher: onRequestTeacher,
      ),
      SizedBox(height: gapXl),
      const SectionHeader(title: '支持与工具'),
      const ProfileSupportGroup(),
      SizedBox(height: gapXl),
      const SectionHeader(title: '安全与退出'),
      ProfileSecurityGroup(onSignOut: onSignOut),
    ];

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        pagePadding,
        gapXl,
        pagePadding,
        MediaQuery.paddingOf(context).bottom + pagePadding,
      ),
      sliver: SliverList.list(children: children),
    );
  }
}
