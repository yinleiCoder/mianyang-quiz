// 切题时收起软键盘：**只收文本输入框的焦点**。
//
// 不能无脑 `primaryFocus.unfocus()`：如果焦点已经在页面的 FocusScope
// （没有输入框聚焦时的默认状态）或某个按钮上，unfocus 会把焦点交给
// **路由的 scope** —— 答题页的 Shortcuts 位于它下面，之后 F4/F5/Enter
// 会全部静默失效。按钮不弹键盘，本来也没有收走焦点的必要。
//
// 判断"焦点是不是在文本输入"：EditableText 是 TextField 的内部实现，
// 焦点节点的 context 向上找得到它，就说明软键盘可能正开着。

import 'package:material_ui/material_ui.dart';

void unfocusTextInput() {
  final focus = FocusManager.instance.primaryFocus;
  final context = focus?.context;
  if (focus == null || context == null) return;
  if (focus is FocusScopeNode) return;
  if (context.findAncestorWidgetOfExactType<EditableText>() == null) return;
  focus.unfocus();
}
