// 文本输入框里的 Enter 归谁：作答中还给输入法，已判定（readOnly）后放行给页面快捷键。
//
// 这层 Shortcuts 会把 Enter **吃掉**（DoNothingAndStopPropagationTextIntent），
// 而判定之后页面层的 Enter 已经变成「继续/完成」。两者必须在同一处切换，
// 否则填空/复合题答错后按 Enter 没有反应（2026-12-01 的实测顺序：
// 输入框的 Shortcuts 比页面 Shortcuts 更靠近焦点，先接住按键）。
//
// 从 fill_blank_input_view.dart 拆出来：那里贴着 200 行上限，而这段语义
// （什么时候该吞 Enter）值得单独写清楚。

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class AnswerEnterGuard extends StatelessWidget {
  const AnswerEnterGuard({
    super.key,
    required this.readOnly,
    required this.child,
  });

  /// 已判定 / 复盘时放行 Enter：让页面快捷键把它解释成「继续/完成」。
  final bool readOnly;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: readOnly ? const <ShortcutActivator, Intent>{} : _imeEnter,
      child: child,
    );
  }

  /// 作答中把 Enter 还给输入法：页面级的「Enter 作答」比
  /// WidgetsApp 的 DefaultTextEditingShortcuts 更靠近焦点。
  static const _imeEnter = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.enter):
        DoNothingAndStopPropagationTextIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter):
        DoNothingAndStopPropagationTextIntent(),
  };
}
