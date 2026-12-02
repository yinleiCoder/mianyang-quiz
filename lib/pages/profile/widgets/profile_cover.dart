// 「我的」页头部的封面图：本地预览 > 已上传背景 > 默认渐变 + 熊猫。
//
// 2026-12-02 从 profile_sliver_header.dart 拆出来（那个文件要管折叠进度、
// 收起态配色与标题，再塞下两个封面分支就超过 200 行红线了）。
//
// 不负责：黑色渐变遮罩与用户资料（在 profile_backdrop.dart）。

import 'dart:io';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class ProfileCover extends StatelessWidget {
  const ProfileCover({
    super.key,
    required this.profile,
    this.localBackgroundPath,
  });

  final Profile profile;

  /// 刚选中的本地背景（立即预览）；null 时读 profile.backgroundUrl。
  final String? localBackgroundPath;

  @override
  Widget build(BuildContext context) {
    final localPath = localBackgroundPath;
    if (localPath != null) {
      // 本地预览限制解码宽度：选图允许 2048，铺满头部不需要原图。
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
