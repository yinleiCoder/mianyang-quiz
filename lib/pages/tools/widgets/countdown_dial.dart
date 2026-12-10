// 倒计时的大表盘：一圈进度 + 中间的大号剩余时间。
//
// 最后 10 秒的"闪烁"用**整秒奇偶切换透明度**，不用循环 AnimationController：
// 循环动画会让 widget 测试的 pumpAndSettle 永远等不到静止；整秒切换由控制器
// 每秒的 notify 驱动，行为确定、也好断言。
//
// 不负责计时（CountdownController 的事），也不负责按钮。

import 'dart:math' as math;

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/tools/state/countdown_controller.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';

class CountdownDial extends StatelessWidget {
  const CountdownDial({
    super.key,
    required this.controller,
    required this.size,
  });

  final CountdownController controller;
  final double size;

  String _statusLabel() => switch (controller.status) {
    CountdownStatus.idle => '准备开始',
    CountdownStatus.running => '进行中',
    CountdownStatus.paused => '已暂停',
    CountdownStatus.finished => '时间到',
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final low = controller.isLow;
    final finished = controller.status == CountdownStatus.finished;
    // 低时间时整秒在红/浅红之间跳，形成"闪烁"；结束后停在红色，一眼可辨。
    final dim = low && controller.displayRemaining.inSeconds.isOdd;
    final digitColor = finished
        ? scheme.error
        : (low
              ? scheme.error.withValues(alpha: dim ? 0.35 : 1)
              : scheme.onSurface);
    final fontSize = (size * 0.22).clamp(28.0, 120.0).toDouble();
    final stroke = (size * 0.055).clamp(8.0, 22.0).toDouble();
    final time = Formatters.clock(controller.displayRemaining);

    return Semantics(
      container: true,
      label: '倒计时 $time，${_statusLabel()}',
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _DialPainter(
                  progress: controller.progress,
                  color: low ? scheme.error : scheme.primary,
                  track: scheme.surfaceContainerHighest,
                  stroke: stroke,
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      time,
                      style: AppTextStyles.number(context).copyWith(
                        fontSize: fontSize,
                        height: 1.1,
                        color: digitColor,
                        // 等宽数字：否则秒数跳动时整块时间会左右抖。
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    SizedBox(height: AppMetrics.gapXs.r),
                    Text(
                      _statusLabel(),
                      style: AppTextStyles.caption(context).copyWith(
                        color: low || finished
                            ? scheme.error
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.stroke,
  });

  final double progress;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke;
}
