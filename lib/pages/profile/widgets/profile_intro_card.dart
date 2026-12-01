// 「我的」头部下方第一张卡：教师审核提示 + 就读信息。
//
// 2026-12-01 改 SliverAppBar 时从 ProfileHeader 里挪出来的：头部要放头像/姓名/
// 身份与学校 chips，再把「就读信息」「审核中」也塞进去会挤爆 340 的展开高度。
// 这两项本来就是"补充说明"，放在头部正下方的卡片里更合适。
//
// 教师（已通过）没有班级与专业，不显示就读行；教师待审核仍在学生阶段，照常显示。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class ProfileIntroCard extends StatelessWidget {
  const ProfileIntroCard({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final identity = profile.identityValue;
    final pending = identity == Identity.teacherPending;
    final showEnrollment = identity != Identity.teacher;
    if (!pending && !showEnrollment) return const SizedBox.shrink();

    return DuoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pending)
            const _InfoRow(
              icon: Icons.hourglass_top_rounded,
              tone: DuoIconBadgeTone.warning,
              text: '教师身份审核中：学校管理员通过后即可出题',
            ),
          if (pending && showEnrollment) SizedBox(height: AppMetrics.gapMd.r),
          if (showEnrollment)
            _InfoRow(
              icon: Icons.badge_outlined,
              tone: DuoIconBadgeTone.neutral,
              text: _enrollmentText(profile),
            ),
        ],
      ),
    );
  }
}

/// 就读信息拼成一行；一项都没填时给一句可行动的提示，而不是留白。
String _enrollmentText(Profile profile) {
  final parts = <String>[
    if (profile.enrollYear != null)
      Formatters.enrollmentYear(profile.enrollYear),
    if (profile.majorCategory?.isNotEmpty ?? false) profile.majorCategory!,
    // 0063 起班级是实体、专业由它派生：有班级就报班级名，
    // 只有老数据（未分班、专业还是自由文本）才退回报专业名。
    if (profile.className?.isNotEmpty ?? false)
      profile.className!
    else if (profile.major?.isNotEmpty ?? false)
      profile.major!,
  ];
  return parts.isEmpty ? '就读信息还没填，点「修改就读信息」补上' : parts.join(' · ');
}

/// 卡片里的一行小提示：图标 + 一句话。
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.tone, required this.text});

  final IconData icon;
  final DuoIconBadgeTone tone;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DuoIconBadge(icon: icon, tone: tone, size: 32, filled: false),
        SizedBox(width: AppMetrics.gapMd.r),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.body(context).copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13.sp,
            ),
          ),
        ),
      ],
    );
  }
}
