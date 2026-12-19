// 首页签到区的宽屏装饰动画（2026-12-01；2026-12 性能优化）。
//
// 宽屏（≥900）下月历 3/7、右侧信息 4/7；标题与统计卡之间原来是一大块空白，
// 用「首页签到处展览」填上。**只在宽屏分支构建**：这份 JSON 有 910KB，
// 窄屏没有这块空白，没必要为它解码。
//
// 2026-12 性能优化：首帧先占同尺寸空位，等首帧画完再构建 Lottie。
// 原来宽屏首页第一次出现在 watchPerformance 里首帧构建 20ms（超 16ms 预算），
// 就是因为 910KB 的解析与首页骨架抢了同一帧；延后一帧后首屏先出来，动画随后补上。
//
// 外面包 RepaintBoundary：动画每帧重绘，不该带着整张签到卡一起重画。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/app_lottie.dart';

class CheckinShowcase extends StatefulWidget {
  const CheckinShowcase({super.key});

  @override
  State<CheckinShowcase> createState() => _CheckinShowcaseState();
}

class _CheckinShowcaseState extends State<CheckinShowcase> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    // 首帧之后下一帧再挂 Lottie：不拖慢首页第一次绘制。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const SizedBox.expand();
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
