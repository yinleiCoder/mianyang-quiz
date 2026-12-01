// 提交当前题作答的意图。
//
// 填空题在输入框里按 Enter 时，键由填充框自己的 Shortcuts 还给 IME；
// 输入法确认后走 TextField.onSubmitted → Actions.maybeInvoke(context,
// SubmitAnswerIntent())。练习页注册这个 Intent；考试/题库预览没有注册，
// maybeInvoke 会安全地返回 null（不要用 Actions.invoke，它在找不到 Action 时会抛）。

import 'package:material_ui/material_ui.dart';

class SubmitAnswerIntent extends Intent {
  const SubmitAnswerIntent();
}
