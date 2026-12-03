// 签到时「今天」那枚圆圈的呼吸缩放（2026-12-02 用户口径：像「默默背单词」）。
//
// 2026-12-03 口径修正：**从原大小放大，再缩回原大小**，不再先缩到 1 以下——
// 之前 0.94 ↔ 1.06 的往返看起来像"抖了一下"，看不出呼吸感。
//
// 只负责缩放，不画圆：颜色/尺寸/文字仍由 checkin_month_grid 的 _DayCell 决定，
// 这样「签到主色圆 / 今天浅灰圆」的口径不用复制第二份。
//
// ⚠ 循环动画会让 pumpAndSettle 永远等不到静止。测试入口（test/flutter_test_config.dart）
// 把 debugPauseAnimations 置 true，只停在起始帧（scale = 1.0）；生产端不降级
//（项目明确不做 prefers-reduced-motion 分支）。

import 'package:material_ui/material_ui.dart';

class CheckinTodayCircle extends StatefulWidget {
  const CheckinTodayCircle({super.key, required this.child});

  final Widget child;

  /// 测试专用：为 true 时不调度动画帧（只渲染 scale = 1.0 的静止帧）。
  static bool debugPauseAnimations = false;

  @override
  State<CheckinTodayCircle> createState() => _CheckinTodayCircleState();
}

class _CheckinTodayCircleState extends State<CheckinTodayCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 1.12,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    if (CheckinTodayCircle.debugPauseAnimations) {
      // 起始帧 → scale = 1.0，测试看到的圆与未加动画时一样大。
      _controller.value = 0;
    } else {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: _scale, child: widget.child);
  }
}
