// 草稿画板上的一笔：采样点 + 线宽。
//
// 不可变数据：提交时点表已经 List.unmodifiable，画板与画笔都只读它。
// 宽度随笔画各自记录——同一份草稿里可能混着不同屏幕/不同缩放下画的笔迹。

import 'dart:ui';

class ScratchStroke {
  const ScratchStroke({required this.points, required this.width});

  /// 这一笔的采样点（画布局部坐标，已抽稀）。
  final List<Offset> points;

  /// 线宽（逻辑像素，提交那一刻按屏幕缩放取的值）。
  final double width;
}
