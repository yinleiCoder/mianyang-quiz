// Lottie 播放器薄封装（2026-12-01）。
//
// 职责：统一资源路径、尺寸、灰度滤镜与「测试时暂停」开关；不做业务判断。
// 不负责：挑选播哪个动画（调用方从 values/AppAnimations 取常量）。
//
// 两条约定：
//   1. **所有 Lottie 都走这里**，页面里不要直接 import package:lottie。
//      这样测试只需要一个开关就能让全仓循环动画停下来（见 test/flutter_test_config.dart），
//      否则 `pumpAndSettle` 会被永不结束的动画挂死。
//   2. 灰度用于「连续签到断了」的火苗：暂停 + 去色，签到后 animate 变 true 会重新起播
//      （lottie 的 didUpdateWidget 已在 animate 变化时 restart，不需要额外 key）。

import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

class AppLottie extends StatelessWidget {
  const AppLottie({
    super.key,
    required this.asset,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.animate = true,
    this.repeat = true,
    this.grayscale = false,
    this.opacity = 1,
    this.semanticLabel,
    this.addRepaintBoundary = true,
  });

  /// 资源路径，取自 `AppAnimations`。
  final String asset;

  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;

  /// 是否播放；测试配置会把全局开关置为暂停。
  final bool animate;

  final bool repeat;

  /// 灰度滤镜（火苗断签时用）。
  final bool grayscale;

  /// 整体透明度，灰火苗可再压暗一点。
  final double opacity;

  final String? semanticLabel;

  /// 910KB 的签到展览必须开；小图标可关掉省一层合成。
  final bool addRepaintBoundary;

  /// 测试专用：置 true 后所有 AppLottie 只显示首帧、不调度帧。
  @visibleForTesting
  static bool debugPauseAnimations = false;

  static const ColorFilter _grayscaleFilter = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) {
    final effectiveAnimate = animate && !debugPauseAnimations;
    Widget child = Lottie.asset(
      asset,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      animate: effectiveAnimate,
      repeat: repeat,
      addRepaintBoundary: addRepaintBoundary,
      // 资源缺失/解码失败时给一个同尺寸空位，别让整页进错误边界。
      errorBuilder: (context, error, stackTrace) =>
          SizedBox(width: width, height: height),
    );
    if (grayscale) {
      child = ColorFiltered(colorFilter: _grayscaleFilter, child: child);
    }
    if (opacity < 1) {
      child = Opacity(opacity: opacity.clamp(0, 1), child: child);
    }
    if (semanticLabel != null) {
      child = Semantics(image: true, label: semanticLabel, child: child);
    }
    return child;
  }
}
