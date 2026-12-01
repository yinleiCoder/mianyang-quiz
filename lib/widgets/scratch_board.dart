// 草稿画布：一整块自由书写区域（手指 / 触控笔 / 鼠标都能写）。
//
// 交互（参考「做草稿」效果图）：顶栏左侧关闭、右侧撤销/清空/重做；下方整块是纸面。
// 笔画表由外部持有：打开时传入初始笔画，之后每次提交/撤销/重做/清空都通过 onChanged
// 同步回去 —— 所以即使系统返回键直接关掉弹层，已提交的笔画也不会丢。
//
// 键盘：Esc 关闭 / Ctrl+Z 撤销 / Ctrl+Y 重做 / Delete 清空（见 scratch_shortcuts.dart）。
//
// 性能：移动中只推 ValueNotifier 让画布重绘，不 setState（否则每帧都会重建顶栏）；
// 只有离散动作（提交、撤销、重做、清空）才重建一次，用来更新按钮的可用态。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import 'scratch_painter.dart';
import 'scratch_shortcuts.dart';
import 'scratch_stroke.dart';
import 'scratch_toolbar.dart';

class ScratchBoard extends StatefulWidget {
  const ScratchBoard({
    super.key,
    required this.initial,
    required this.onChanged,
    required this.onClose,
  });

  /// 这道题已有的笔画（打开时复制一份，画板不会改到调用方的列表）。
  final List<ScratchStroke> initial;

  /// 笔画变更回调（提交/撤销/重做/清空时各一次，传列表副本）。
  final ValueChanged<List<ScratchStroke>> onChanged;

  final VoidCallback onClose;

  @override
  State<ScratchBoard> createState() => _ScratchBoardState();
}

class _ScratchBoardState extends State<ScratchBoard> {
  /// 已提交的笔画。**每次变更都换一个新列表**，不原地改。
  late List<ScratchStroke> _strokes = List.of(widget.initial);

  /// 撤销栈：撤销下来的笔画先放这里，重做时原样拿回去；落新笔即清空。
  final List<ScratchStroke> _undone = [];

  /// 正在画的一笔（指针按下到抬起之间的采样点）。
  final List<Offset> _active = [];

  /// 当前独占画布的指针 id：多指同时按下时只认第一根，其余视作误触。
  int? _pointer;

  /// 重绘信号：移动中只让画笔重画，不重建 Widget。
  final ValueNotifier<int> _revision = ValueNotifier(0);

  /// 新笔画的线宽（build 时按屏幕缩放取一次；已提交的笔画各自记着当时的宽度）。
  double _width = 3;

  @override
  void dispose() {
    _revision.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _active
      ..clear()
      ..add(event.localPosition);
    _revision.value++;
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    // 抽稀：离上一个采样点太近的点不记，减少绘制量、也压掉抖动
    if ((event.localPosition - _active.last).distance < 1.5) return;
    _active.add(event.localPosition);
    _revision.value++;
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    _commit();
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    // 被打断也把已经画下的部分留下，不让用户的一笔凭空消失
    _commit();
  }

  void _commit() {
    setState(() {
      _pointer = null;
      if (_active.isEmpty) return;
      _strokes = [
        ..._strokes,
        ScratchStroke(points: List.unmodifiable(_active), width: _width),
      ];
      _undone.clear();
      _active.clear();
    });
    _notify();
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() {
      _undone.add(_strokes.last);
      _strokes = _strokes.sublist(0, _strokes.length - 1);
    });
    _notify();
  }

  void _redo() {
    if (_undone.isEmpty) return;
    setState(() => _strokes = [..._strokes, _undone.removeLast()]);
    _notify();
  }

  void _clear() {
    if (_strokes.isEmpty && _undone.isEmpty) return;
    setState(() {
      _strokes = [];
      _undone.clear();
    });
    _notify();
  }

  void _notify() => widget.onChanged(List.of(_strokes));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    _width = 3.r;

    return ScratchShortcuts(
      canUndo: _strokes.isNotEmpty,
      canRedo: _undone.isNotEmpty,
      canClear: _strokes.isNotEmpty || _undone.isNotEmpty,
      onClose: widget.onClose,
      onUndo: _undo,
      onRedo: _redo,
      onClear: _clear,
      child: SafeArea(
        child: Column(
          children: [
            ScratchToolbar(
              canUndo: _strokes.isNotEmpty,
              canRedo: _undone.isNotEmpty,
              canClear: _strokes.isNotEmpty || _undone.isNotEmpty,
              onClose: widget.onClose,
              onUndo: _undo,
              onClear: _clear,
              onRedo: _redo,
            ),
            Expanded(
              child: ClipRect(
                child: Listener(
                  key: const ValueKey('scratch-canvas'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _onPointerDown,
                  onPointerMove: _onPointerMove,
                  onPointerUp: _onPointerUp,
                  onPointerCancel: _onPointerCancel,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: ScratchPainter(
                        strokes: _strokes,
                        active: _active,
                        color: scheme.onSurface,
                        width: _width,
                        repaint: _revision,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
