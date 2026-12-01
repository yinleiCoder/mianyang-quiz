// 熊猫情绪插画（assets/svgs/，1024 viewBox）的薄封装。
//
// 2026-12-01 用户要求：空状态、404、签到、登录等位置用这些插画增加生命力。
// 统一封装的目的与 AppLottie 相同：路径集中在 values/AppPandas，页面不散写文件名；
// 尺寸/透明度/无障碍语义只在一处处理。

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

class AppPanda extends StatelessWidget {
  const AppPanda({
    super.key,
    required this.asset,
    this.size,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.opacity = 1,
    this.semanticLabel,
  });

  /// 资源路径，取自 `AppPandas`。
  final String asset;

  /// 正方形简写；给了它就不再读 width/height。
  final double? size;

  final double? width;
  final double? height;
  final BoxFit fit;
  final double opacity;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    Widget child = SvgPicture.asset(
      asset,
      width: size ?? width,
      height: size ?? height,
      fit: fit,
      semanticsLabel: semanticLabel,
      // 资源缺失时 SvgPicture 会画一个红色错误框；给同尺寸占位更安静。
      placeholderBuilder: (context) =>
          SizedBox(width: size ?? width, height: size ?? height),
    );
    if (opacity < 1) {
      child = Opacity(opacity: opacity.clamp(0, 1), child: child);
    }
    return child;
  }
}
