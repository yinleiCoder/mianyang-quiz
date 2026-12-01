// 「我的」页的沉浸式头部（2026-12-01）。
//
// 结构：SliverAppBar（pinned、收起后黑底）→ FlexibleSpaceBar →
// 背景图（用户自定义 / 默认渐变+熊猫）→ 黑色上下渐变遮罩 → 底部的用户资料。
//
// 关键口径：
//   · 用户资料位于 SliverAppBar 内、**无卡片无边框**、宽度占满；
//   · 渐变是黑色：顶部 ~45% 保证状态栏与标题可读，中部透明，底部 ~80% 托住姓名/chips；
//   · 不要在外层再套 SafeArea(top:true)，顶部 inset 由 SliverAppBar 处理。
//   · 2026-12-01 用户口径：AppBar 里**不要「我的」标题**（底部导航已经标了），
//     只留右侧两颗动作按钮。
//
// 不负责：选图/上传（profile_background_picker.dart + profile_page.dart）。

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_header.dart';

class ProfileSliverHeader extends StatelessWidget {
  const ProfileSliverHeader({
    super.key,
    required this.profile,
    required this.schoolName,
    required this.localBackgroundPath,
    required this.uploading,
    required this.onPickBackground,
    required this.onSettings,
  });

  final Profile profile;
  final String? schoolName;

  /// 刚选中的本地背景（立即预览）；null 时读 profile.backgroundUrl。
  final String? localBackgroundPath;

  final bool uploading;
  final VoidCallback onPickBackground;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final pagePadding = AppMetrics.pagePadding.r;

    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: 340.r,
      automaticallyImplyLeading: false,
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      // 不显示「我的」标题（2026-12-01 用户要求）；收起态只留背景与动作按钮。
      actions: [
        // 两颗相邻 Tooltip 各包一层 Semantics(container: true)：Windows 无障碍桥
        // 会把相邻 Tooltip 的语义节点并成一个，第二个气泡变成孤儿
        //（flutter/flutter#197194，与 practice_icon_action 同一处理）。
        Semantics(
          container: true,
          child: IconButton(
            tooltip: '更换背景',
            onPressed: uploading ? null : onPickBackground,
            icon: uploading
                ? SizedBox(
                    width: 20.r,
                    height: 20.r,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.photo_camera_back_outlined),
          ),
        ),
        Semantics(
          container: true,
          child: IconButton(
            tooltip: '设置',
            onPressed: onSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Stack(
          fit: StackFit.expand,
          children: [
            KeyedSubtree(
              key: const ValueKey('profile-cover'),
              child: _Cover(
                profile: profile,
                localBackgroundPath: localBackgroundPath,
              ),
            ),
            // 黑色渐变：顶部让状态栏/标题可读，底部托住白字。中部留透明露出照片。
            const DecoratedBox(
              key: ValueKey('profile-cover-gradient'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x73000000),
                    Color(0x00000000),
                    Color(0xCC000000),
                  ],
                  stops: [0, 0.42, 1],
                ),
              ),
            ),
            Positioned(
              left: pagePadding,
              right: pagePadding,
              bottom: AppMetrics.gapLg.r,
              child: ProfileHeader(profile: profile, schoolName: schoolName),
            ),
          ],
        ),
      ),
    );
  }
}

/// 背景层：本地预览 > 已上传背景 > 默认渐变 + 熊猫。
class _Cover extends StatelessWidget {
  const _Cover({required this.profile, required this.localBackgroundPath});

  final Profile profile;
  final String? localBackgroundPath;

  @override
  Widget build(BuildContext context) {
    final localPath = localBackgroundPath;
    if (localPath != null) {
      // 本地预览限制解码宽度：选图允许 2048，铺满 340 高的头部不需要原图。
      final dpr = MediaQuery.devicePixelRatioOf(context);
      return Image.file(
        File(localPath),
        fit: BoxFit.cover,
        cacheWidth: (1280 * dpr).round().clamp(1, 2048),
        errorBuilder: (context, error, stackTrace) => const _FallbackCover(),
      );
    }

    final url = OssUrl.background(profile.backgroundUrl);
    if (url.isEmpty) return const _FallbackCover();
    return AppNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      memCacheWidth: OssUrl.backgroundWidth,
      placeholder: (context, _) => const ColoredBox(color: Colors.black),
      errorWidget: (context, _, _) => const _FallbackCover(),
    );
  }
}

/// 没有自定义背景时的默认封面：主题渐变 + 一只半透明熊猫，不至于是一片空白。
class _FallbackCover extends StatelessWidget {
  const _FallbackCover();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.primaryContainer],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -20.r,
            bottom: 48.r,
            child: AppPanda(
              asset: AppPandas.playing,
              size: 170.r,
              opacity: 0.35,
            ),
          ),
        ],
      ),
    );
  }
}
