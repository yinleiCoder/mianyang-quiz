// 草稿画板的画笔：把已提交的笔画与正在画的那一笔画出来。
//
// 重绘由外部传入的 Listenable 驱动：手指移动时只重绘 Canvas，不重建 Widget
// （否则手指每动一下，顶栏的一排按钮也跟着重建一次）。

import 'package:material_ui/material_ui.dart';
import 'scratch_stroke.dart';

class ScratchPainter extends CustomPainter {
  ScratchPainter({
    required this.strokes,
    required this.active,
    required this.color,
    required this.width,
    required Listenable repaint,
  }) : super(repaint: repaint);

  /// 已提交的笔画。
  final List<ScratchStroke> strokes;

  /// 正在画的那一笔的采样点（没有则为空列表）。
  final List<Offset> active;

  /// 墨色（跟随主题的 onSurface，深浅色都成立）。
  final Color color;

  /// 新笔画的线宽。
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      _paintStroke(canvas, stroke.points, stroke.width);
    }
    _paintStroke(canvas, active, width);
  }

  void _paintStroke(Canvas canvas, List<Offset> points, double strokeWidth) {
    if (points.isEmpty) return;
    // 点一下不移动：画成一个圆点，否则 Path 什么都画不出来
    if (points.length == 1) {
      final dot = Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;
      canvas.drawCircle(points.first, strokeWidth / 2, dot);
      return;
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    // 二次贝塞尔经过相邻采样点的中点：手指的锯齿被磨平，整体走向不变
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final mid = Offset(
        (points[i].dx + points[i + 1].dx) / 2,
        (points[i].dy + points[i + 1].dy) / 2,
      );
      path.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant ScratchPainter oldDelegate) {
    // 笔画表是原地增删的，引用比较发现不了变化；真正的重绘节流由 repaint
    // 这个 Listenable 负责，这里只在离散重建（提交/撤销/重做/清空）时重画。
    return true;
  }
}
