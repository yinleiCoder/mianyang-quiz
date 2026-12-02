// 「我的」页头部的背景层：封面 + 底部渐变 + 底部的用户资料，整体按
// 折叠进度淡出（收起时由 SliverAppBar 的 surface 底色接手）。
//
// 2026-12-02 用户口径：顶部不要再压暗（照片完整露出），只在用户资料区背后
// 留一层渐变；渐变起点略高于资料块，而不是铺满整高。
//
// 2026-12-02 单独成文件：架构守卫要求一个文件一个 public class，
// 而"封面图"（profile_cover.dart）与"封面 + 遮罩 + 资料这一叠"是两层。
//
// 不负责：折叠进度怎么算、收起后的配色与标题（profile_sliver_header.dart）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_cover.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_header.dart';

class ProfileBackdrop extends StatelessWidget {
  /// 底部渐变的展开高度（设计稿像素）。展开高度 260 的 58%，比资料块略高。
  static const double _bottomGradientHeight = 150;

  const ProfileBackdrop({
    super.key,
    required this.profile,
    required this.schoolName,
    required this.localBackgroundPath,
    required this.opacity,
    required this.pagePadding,
  });

  final Profile profile;
  final String? schoolName;
  final String? localBackgroundPath;

  /// 1 = 全展开，0 = 全收起。
  final double opacity;

  final double pagePadding;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: opacity,
          child: KeyedSubtree(
            key: const ValueKey('profile-cover'),
            child: ProfileCover(
              profile: profile,
              localBackgroundPath: localBackgroundPath,
            ),
          ),
        ),
        // 2026-12-02 用户口径：顶部不压暗，只在资料区背后留黑渐变托住白字。
        // 高度 150 设计 px = 展开高度 260 的 58%：资料块（头像 64 + 姓名 +
        // 联系方式 + 身份 chips）大约 100~120，150 比它多一点，渐变不会掀到照片中部。
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _bottomGradientHeight.r,
          child: Opacity(
            opacity: opacity,
            child: const DecoratedBox(
              key: ValueKey('profile-cover-gradient'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0xCC000000)],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: pagePadding,
          right: pagePadding,
          bottom: AppMetrics.gapLg.r,
          child: Opacity(
            opacity: opacity,
            child: ProfileHeader(profile: profile, schoolName: schoolName),
          ),
        ),
      ],
    );
  }
}
