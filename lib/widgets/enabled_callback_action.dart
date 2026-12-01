// 带启用开关的 Action：回调是非空类型，不能拿 null 表示禁用。
//
// 禁用时 [Action.isEnabled] 返回 false，ShortcutManager 于是返回 ignored，
// 按键继续冒泡——输入框、外层快捷键才有机会接住。
//
// 从 page_step_shortcuts.dart 抽出来，草稿画板（scratch_shortcuts.dart）用同一份；
// 两处各抄一遍的话，哪天改了"禁用要冒泡"这条，只会改到其中一处。

import 'package:material_ui/material_ui.dart';

class EnabledCallbackAction<T extends Intent> extends Action<T> {
  EnabledCallbackAction({required this.enabled, required this.onInvoke});

  final bool enabled;
  final void Function(T intent) onInvoke;

  @override
  bool isEnabled(T intent) => enabled;

  @override
  Object? invoke(T intent) {
    onInvoke(intent);
    return null;
  }
}
