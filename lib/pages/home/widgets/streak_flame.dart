// 连续签到火苗（2026-12-01）。
//
// 用户口径：
//   · 第一次签到就开始播；连续天数越多火苗越多，**最多 3 个**；
//   · 多出来的火苗用 Transform/Positioned 叠在一个固定尺寸的盒子里，
//     **不改变布局尺寸**（不然标题行会随天数变宽、把文字挤走）；
//   · 断签（streak == 0）时不再播放动画，并加灰色滤镜；再次签到会重新起播。
//
// 档位沿用原来的 7/14 天升级节奏：1–6 天 1 个、7–13 天 2 个、≥14 天 3 个；
// 0 天也画 1 个（灰的）——用户要的是"灰色滤镜"，不是把火苗整个拿掉。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/app_lottie.dart';

class StreakFlame extends StatelessWidget {
  const StreakFlame({super.key, required this.streak});

  final int streak;

  /// 火苗个数：0 天也留 1 个（灰色），之后按 7/14 天升级，最多 3 个。
  static int flameCountFor(int streak) {
    if (streak >= 14) return 3;
    if (streak >= 7) return 2;
    return 1;
  }

  static const double _boxWidth = 56;
  static const double _boxHeight = 48;

  @override
  Widget build(BuildContext context) {
    final active = streak > 0;
    final count = flameCountFor(streak);

    return SizedBox(
      key: const ValueKey('streak-flame'),
      width: _boxWidth.r,
      height: _boxHeight.r,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // 第三个火苗在最左，略小、略低，被主火苗挡住一部分。
          if (count >= 3)
            Positioned(
              left: -2.r,
              bottom: 2.r,
              child: Transform.scale(
                scale: 0.72,
                alignment: Alignment.bottomCenter,
                child: _flame(active, key: 'streak-flame-extra-2', dim: 0.55),
              ),
            ),
          // 第二个火苗在右侧，稍小。
          if (count >= 2)
            Positioned(
              right: -2.r,
              bottom: 1.r,
              child: Transform.scale(
                scale: 0.82,
                alignment: Alignment.bottomCenter,
                child: _flame(active, key: 'streak-flame-extra-1', dim: 0.7),
              ),
            ),
          _flame(active, key: 'streak-flame-main', dim: 1),
        ],
      ),
    );
  }

  Widget _flame(bool active, {required String key, required double dim}) {
    return AppLottie(
      key: ValueKey(key),
      asset: AppAnimations.flame,
      width: 34.r,
      height: 46.r,
      animate: active,
      repeat: true,
      grayscale: !active,
      opacity: active ? dim : 0.75 * dim,
      semanticLabel: active ? '连续签到 $streak 天' : '尚未连续签到',
    );
  }
}
