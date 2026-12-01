// 壳快捷键组件：Ctrl+D / Ctrl+E 的回调、长按去重、输入框聚焦时仍生效。
//
// 路由级的行为（真的打开组卷/考试、全屏页不生效）在
// app_shell_shortcuts_test.dart 里用 AppShell + GoRouter 验证。

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/shell/widgets/shell_shortcuts.dart';

void main() {
  testWidgets('Ctrl+D / Ctrl+E 各触发一次', (tester) async {
    var starts = 0;
    var exams = 0;
    await _pump(
      tester,
      onStartPractice: () => starts++,
      onTakeExam: () => exams++,
    );

    await _pressCtrl(tester, LogicalKeyboardKey.keyD);
    expect(starts, 1);
    expect(exams, 0);

    await _pressCtrl(tester, LogicalKeyboardKey.keyE);
    expect(exams, 1);
  });

  testWidgets('只按字母键不触发', (tester) async {
    var starts = 0;
    await _pump(tester, onStartPractice: () => starts++, onTakeExam: () {});

    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.pump();

    expect(starts, 0);
  });

  testWidgets('长按 Ctrl+D 只触发一次', (tester) async {
    var starts = 0;
    await _pump(tester, onStartPractice: () => starts++, onTakeExam: () {});

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    expect(starts, 1);
  });

  testWidgets('输入框聚焦时 Ctrl+D 仍然有效', (tester) async {
    var starts = 0;
    await _pump(
      tester,
      onStartPractice: () => starts++,
      onTakeExam: () {},
      child: const TextField(),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await _pressCtrl(tester, LogicalKeyboardKey.keyD);

    expect(starts, 1);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required VoidCallback onStartPractice,
  required VoidCallback onTakeExam,
  Widget? child,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ShellShortcuts(
          onStartPractice: onStartPractice,
          onTakeExam: onTakeExam,
          child: child ?? const Center(child: Text('壳')),
        ),
      ),
    ),
  );
  await tester.pump(); // FocusScope.autofocus 生效
}

Future<void> _pressCtrl(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
}
