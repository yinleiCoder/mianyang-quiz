// 「我的」页头部的用户资料内容（2026-12-01 改版；2026-12-03 对齐与字号）。
//
// 与旧版（DuoCard 卡片 + 就读信息）的区别：
//   · **没有卡片/边框**，直接铺在封面图与黑渐变上，宽度由头部决定；
//   · 文字一律白色，身份/学校改成半透明黑底的 hero chip，保证压在照片上也读得清；
//   · 就读信息与「教师审核中」移到下方 ProfileIntroCard（见 profile_intro_card.dart）。
//
// 2026-12-03 用户口径：资料列与头像**顶部对齐**（原来是底对齐，头像看起来贴在
// chips 旁边）；姓名 22 → 18；姓名与手机号之间的间距收紧。
//
// 不负责：封面图与渐变（profile_sliver_header.dart / profile_fixed_header.dart）、
// 学校名查询（页面查好传进来）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.profile,
    this.schoolName,
    this.opacity = 1,
  });

  final Profile profile;

  /// 学校名（页面查好）；null = 未绑定或学校列表还没回来。
  final String? schoolName;

  /// 折叠进度对应的整体透明度（1 = 展开，0 = 收起）。文字与 chip 直接按
  /// alpha 绘制，避免给整块资料套 Opacity；只有头像图片仍需要一层小 Opacity。
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final identity = profile.identityValue;
    final phone = formatPhone(profile.phone);
    final email = displayEmail(profile.email);
    final fade = opacity.clamp(0.0, 1.0);
    final avatar = Container(
      padding: EdgeInsets.all(2.r),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.24 * fade),
          width: 2.r,
        ),
      ),
      child: UserAvatar(
        initial: profile.initial,
        avatarUrl: profile.avatarUrl,
        size: 64,
      ),
    );

    return Row(
      // 资料列与头像顶部对齐（2026-12-03 用户口径）：底对齐时头像会贴在
      // 身份 chips 旁边，和姓名差了一整行的距离。
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (fade >= 1) avatar else Opacity(opacity: fade, child: avatar),
        SizedBox(width: AppMetrics.gapLg.r),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                profile.name.isEmpty ? '未填写姓名' : profile.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.sectionTitle(context).copyWith(
                  color: Colors.white.withValues(alpha: fade),
                  // sectionTitle 的字阶是 16/24；名字定在 18（比正文大一档），
                  // 行高仍按 24 算——否则行盒会随字号比例变高，和手机号更空。
                  fontSize: 18.sp,
                  height: 24 / 18,
                ),
              ),
              if (phone.isNotEmpty) ...[
                SizedBox(height: 2.r),
                _HeroLine(text: phone, opacity: fade),
              ],
              if (email.isNotEmpty) ...[
                SizedBox(height: 2.r),
                _HeroLine(text: email, opacity: fade),
              ],
              if (phone.isEmpty && email.isEmpty) ...[
                SizedBox(height: 2.r),
                _HeroLine(text: '未绑定手机号 / 邮箱', opacity: fade),
              ],
              SizedBox(height: AppMetrics.gapSm.r),
              Wrap(
                spacing: AppMetrics.gapXs.r,
                runSpacing: AppMetrics.gapXs.r,
                children: [
                  _HeroChip(label: identity.label, opacity: fade),
                  if (profile.isAdmin) _HeroChip(label: '管理员', opacity: fade),
                  _HeroChip(
                    label: schoolName ?? '未绑定学校',
                    icon: Icons.account_balance_outlined,
                    opacity: fade,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 白色小字：手机号 / 邮箱，压在深色渐变上。
class _HeroLine extends StatelessWidget {
  const _HeroLine({required this.text, required this.opacity});

  final String text;
  final double opacity;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AppTextStyles.caption(context)
        .copyWith(color: Colors.white.withValues(alpha: 0.7 * opacity)),
  );
}

/// 半透明黑底 chip：身份 / 管理员 / 学校。
class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.label, this.icon, required this.opacity});

  final String label;
  final IconData? icon;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppMetrics.gapSm.r,
        vertical: 3.r,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.38 * opacity),
        borderRadius: BorderRadius.circular(AppMetrics.radiusFull.r),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.24 * opacity),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 13.r,
              color: Colors.white.withValues(alpha: 0.7 * opacity),
            ),
            SizedBox(width: 3.r),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: opacity),
            ),
          ),
        ],
      ),
    );
  }
}
