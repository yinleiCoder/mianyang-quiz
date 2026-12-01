// 全站键盘快捷键的唯一定义处：键位 + 提示文案。
//
// Intent/Action 属于 widgets 层（见 widgets/page_step_shortcuts.dart）；
// 这里只放"按哪个键、tooltip 写什么"。两者放在一起，改键位时不会出现
// "快捷键改了、tooltip 还写着旧键"。
//
// 全部 includeRepeats: false：长按 F5 不该连续翻页，长按 Ctrl+D 也不该连开页面。

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

abstract final class AppShortcuts {
  /// 打开组卷页（等价首页「开始一次练习」）。
  static const SingleActivator startPractice = SingleActivator(
    LogicalKeyboardKey.keyD,
    control: true,
    includeRepeats: false,
  );

  /// 打开考试列表（等价首页「参加考试」）。
  static const SingleActivator takeExam = SingleActivator(
    LogicalKeyboardKey.keyE,
    control: true,
    includeRepeats: false,
  );

  /// 上一题。
  static const SingleActivator previousQuestion = SingleActivator(
    LogicalKeyboardKey.f4,
    includeRepeats: false,
  );

  /// 下一题。末题不映射成交卷。
  static const SingleActivator nextQuestion = SingleActivator(
    LogicalKeyboardKey.f5,
    includeRepeats: false,
  );

  /// 作答（等价练习底栏「作答」）。
  static const SingleActivator submitAnswer = SingleActivator(
    LogicalKeyboardKey.enter,
    includeRepeats: false,
  );

  /// 小键盘回车，与 [submitAnswer] 同义。
  static const SingleActivator submitAnswerNumpad = SingleActivator(
    LogicalKeyboardKey.numpadEnter,
    includeRepeats: false,
  );

  /// 关闭草稿纸（全屏画板）。
  static const SingleActivator closeScratch = SingleActivator(
    LogicalKeyboardKey.escape,
    includeRepeats: false,
  );

  /// 草稿纸撤销。一次按一下撤一笔，长按不连撤。
  static const SingleActivator undoScratch = SingleActivator(
    LogicalKeyboardKey.keyZ,
    control: true,
    includeRepeats: false,
  );

  /// 草稿纸重做。
  static const SingleActivator redoScratch = SingleActivator(
    LogicalKeyboardKey.keyY,
    control: true,
    includeRepeats: false,
  );

  /// 草稿纸清空。
  static const SingleActivator clearScratch = SingleActivator(
    LogicalKeyboardKey.delete,
    includeRepeats: false,
  );

  static const String startPracticeHint = 'Ctrl+D';
  static const String takeExamHint = 'Ctrl+E';
  static const String previousQuestionHint = 'F4';
  static const String nextQuestionHint = 'F5';
  static const String submitAnswerHint = 'Enter';

  /// 判定之后的 Enter 与「继续/完成」是同一个键。
  static const String continueHint = 'Enter';

  static const String closeScratchHint = 'Esc';
  static const String undoScratchHint = 'Ctrl+Z';
  static const String redoScratchHint = 'Ctrl+Y';
  static const String clearScratchHint = 'Delete';

  /// tooltip 文案：`上一题（F4）`。
  static String withHint(String label, String hint) => '$label（$hint）';

  /// 把提示文案拆成键帽：`Ctrl+Z` → `['Ctrl', 'Z']`。
  ///
  /// 键位只有一处的真源是上面的 *Hint；键帽组件按同一个字符串拆，
  /// 就不会出现"指南写着 Ctrl+Z、按钮画着 Ctrl+Y"。
  static List<String> keysOf(String hint) => hint.split('+');
}
