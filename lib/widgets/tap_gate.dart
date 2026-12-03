// 点击闸门：同一颗按钮在 cooldown 内只认第一下。
//
// 做成 builder 是因为 Material 按钮要的是回调，不能在按钮外面包一层
// IgnorePointer/AbsorbPointer——那会把按压态、水波纹和键盘激活一起挡掉。
//
// 这是**防连点**，不是防重复提交的最终防线：真正在途的操作仍应由页面的
// loading/busy 状态禁用按钮。它负责吃掉"手快点了两下"的那一下。

import 'package:material_ui/material_ui.dart';

class TapGate extends StatefulWidget {
  const TapGate({
    super.key,
    required this.onPressed,
    required this.builder,
    this.cooldown = const Duration(milliseconds: 350),
  });

  final VoidCallback? onPressed;
  final Widget Function(VoidCallback? onPressed) builder;
  final Duration cooldown;

  @override
  State<TapGate> createState() => _TapGateState();
}

class _TapGateState extends State<TapGate> {
  DateTime? _lastTapAt;

  void _handle() {
    final callback = widget.onPressed;
    if (callback == null) return;
    final now = DateTime.now();
    final last = _lastTapAt;
    if (last != null && now.difference(last) < widget.cooldown) return;
    _lastTapAt = now;
    callback();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(widget.onPressed == null ? null : _handle);
}
