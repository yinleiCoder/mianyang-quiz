// 答题页快捷键组件：F4/F5/Enter 的启用条件、禁用时继续冒泡、长按不重复，
// 以及切题收走输入焦点之后快捷键仍然有效（必须用 FocusScope，不能用 Focus）。

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

void main() {
  testWidgets('F4/F5 可用时各触发一次', (tester) async {
    var previous = 0;
    var next = 0;
    await _pump(
      tester,
      canPrevious: true,
      canNext: true,
      onPrevious: () => previous++,
      onNext: () => next++,
    );

    await _press(tester, LogicalKeyboardKey.f4);
    await _press(tester, LogicalKeyboardKey.f5);

    expect(previous, 1);
    expect(next, 1);
  });

  testWidgets('F4 禁用时不触发，事件继续冒泡到外层', (tester) async {
    var outer = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Shortcuts(
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.f4): _OuterIntent(),
            },
            child: Actions(
              actions: <Type, Action<Intent>>{
                _OuterIntent: CallbackAction<_OuterIntent>(
                  onInvoke: (_) {
                    outer++;
                    return null;
                  },
                ),
              },
              child: PageStepShortcuts(
                canPrevious: false,
                canNext: true,
                onPrevious: () => fail('禁用时不该调用'),
                onNext: () {},
                child: const Center(child: Text('题')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await _press(tester, LogicalKeyboardKey.f4);

    expect(outer, 1, reason: '禁用 Action 应返回 ignored，让外层 Shortcuts 接住');
  });

  testWidgets('Enter：onSubmit 为 null 时不映射，继续冒泡', (tester) async {
    var outer = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Shortcuts(
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.enter): _OuterIntent(),
            },
            child: Actions(
              actions: <Type, Action<Intent>>{
                _OuterIntent: CallbackAction<_OuterIntent>(
                  onInvoke: (_) {
                    outer++;
                    return null;
                  },
                ),
              },
              child: PageStepShortcuts(
                canPrevious: true,
                canNext: true,
                onPrevious: () {},
                onNext: () {},
                // 考试：没有单题提交 → 不映射 Enter。
                child: const Center(child: Text('题')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await _press(tester, LogicalKeyboardKey.enter);
    expect(outer, 1);
  });

  testWidgets('Enter：可提交时由内层接住，禁用时冒泡', (tester) async {
    var inner = 0;
    var outer = 0;

    Future<void> pumpWith({required bool canSubmit}) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Shortcuts(
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.enter): _OuterIntent(),
            },
            child: Actions(
              actions: <Type, Action<Intent>>{
                _OuterIntent: CallbackAction<_OuterIntent>(
                  onInvoke: (_) {
                    outer++;
                    return null;
                  },
                ),
              },
              child: PageStepShortcuts(
                canPrevious: true,
                canNext: true,
                onPrevious: () {},
                onNext: () {},
                canSubmit: canSubmit,
                onSubmit: () => inner++,
                child: const Center(child: Text('题')),
              ),
            ),
          ),
        ),
      ),
    );

    await pumpWith(canSubmit: true);
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.enter);
    expect(inner, 1);
    expect(outer, 0, reason: '内层接住的键不该继续冒泡');

    await pumpWith(canSubmit: false);
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.enter);
    expect(inner, 1, reason: '不可提交时不触发');
    expect(outer, 1, reason: '禁用时继续冒泡');
  });

  testWidgets('Enter：能提交时提交优先，不能提交但能继续时调 onContinue', (tester) async {
    var submitted = 0;
    var continued = 0;
    var outer = 0;

    Future<void> pumpWith({
      required bool canSubmit,
      required bool canContinue,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Shortcuts(
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.enter): _OuterIntent(),
            },
            child: Actions(
              actions: <Type, Action<Intent>>{
                _OuterIntent: CallbackAction<_OuterIntent>(
                  onInvoke: (_) {
                    outer++;
                    return null;
                  },
                ),
              },
              child: PageStepShortcuts(
                canPrevious: true,
                canNext: true,
                onPrevious: () {},
                onNext: () {},
                canSubmit: canSubmit,
                onSubmit: () => submitted++,
                canContinue: canContinue,
                onContinue: () => continued++,
                child: const Center(child: Text('题')),
              ),
            ),
          ),
        ),
      ),
    );

    await pumpWith(canSubmit: true, canContinue: false);
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.enter);
    expect(submitted, 1);
    expect(continued, 0);

    await pumpWith(canSubmit: false, canContinue: true);
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.enter);
    expect(submitted, 1, reason: '不能提交时不该再提交');
    expect(continued, 1, reason: '判定后 Enter 应变成「继续」');

    await pumpWith(canSubmit: false, canContinue: false);
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.enter);
    expect(continued, 1, reason: '两个都不可用时不该触发');
    expect(outer, 1, reason: '禁用时继续冒泡');
  });

  testWidgets('includeRepeats=false：长按只触发一次', (tester) async {
    var next = 0;
    await _pump(
      tester,
      canPrevious: true,
      canNext: true,
      onPrevious: () {},
      onNext: () => next++,
    );

    await tester.sendKeyDownEvent(LogicalKeyboardKey.f5);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.f5);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.f5);
    await tester.pump();

    expect(next, 1);
  });

  testWidgets('unfocusTextInput 只收输入框焦点，不把页面 scope 收走', (tester) async {
    var next = 0;
    await _pump(
      tester,
      canPrevious: true,
      canNext: true,
      onPrevious: () {},
      onNext: () => next++,
      child: const Center(child: TextField()),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    final textFocus = FocusManager.instance.primaryFocus;
    expect(textFocus, isNotNull);

    unfocusTextInput();
    await tester.pump();
    expect(textFocus!.hasFocus, isFalse, reason: '输入框的焦点应被收走');

    // 焦点已经回到页面的 FocusScope；再调一次不能被收走（否则快捷键失效）。
    unfocusTextInput();
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.f5);
    expect(next, 1, reason: '页面 scope 被 unfocus，说明辅助函数的守卫没生效');
  });

  testWidgets('输入焦点被收走之后，F5 仍然有效（必须用 FocusScope）', (tester) async {
    var next = 0;
    await _pump(
      tester,
      canPrevious: true,
      canNext: true,
      onPrevious: () {},
      onNext: () => next++,
      child: const Center(child: TextField()),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(FocusManager.instance.primaryFocus, isNotNull);

    await _press(tester, LogicalKeyboardKey.f5);
    expect(next, 1, reason: '输入框聚焦时 F5 应冒泡到页面快捷键');

    // 模拟练习页切题时的 unfocus：焦点应回到本组件的 FocusScope，而不是路由 scope。
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();

    await _press(tester, LogicalKeyboardKey.f5);
    expect(next, 2, reason: '焦点收走后快捷键失效，说明用的是 Focus 而不是 FocusScope');
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required bool canPrevious,
  required bool canNext,
  required VoidCallback onPrevious,
  required VoidCallback onNext,
  bool canSubmit = false,
  VoidCallback? onSubmit,
  Widget child = const Center(child: Text('题')),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: PageStepShortcuts(
          canPrevious: canPrevious,
          canNext: canNext,
          canSubmit: canSubmit,
          onPrevious: onPrevious,
          onNext: onNext,
          onSubmit: onSubmit,
          child: child,
        ),
      ),
    ),
  );
  await tester.pump(); // FocusScope.autofocus 生效
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
}

class _OuterIntent extends Intent {
  const _OuterIntent();
}
