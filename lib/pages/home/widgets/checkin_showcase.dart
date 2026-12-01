// 首页签到区的宽屏装饰动画（2026-12-01）。
//
// 宽屏（≥900）下月历 3/7、右侧信息 4/7；标题与统计卡之间原来是一大块空白，
// 用「首页签到处展览」填上。**只在宽屏分支构建**：这份 JSON 有 910KB，
// 窄屏没有这块空白，没必要为它解码。
//
// 外面包 RepaintBoundary：动画每帧重绘，不该带着整张签到卡一起重画。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/app_lottie.dart';

class CheckinShowcase extends StatelessWidget {
  const CheckinShowcase({super.key});

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(
      child: SizedBox.expand(
        child: AppLottie(
          key: ValueKey('checkin-showcase'),
          asset: AppAnimations.checkinShowcase,
          fit: BoxFit.contain,
          semanticLabel: '签到插画',
        ),
      ),
    );
  }
}
