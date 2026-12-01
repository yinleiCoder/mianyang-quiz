// 答题页的键盘快捷键：F4 上一题 / F5 下一题 / Enter 作答（判定后变「继续」）。
//
// 练习与考试共用。共享层只收 bool 与回调，不认识两个模块的 Runner
// （AGENTS.md：widgets/ 不允许出现 runner/sessionId/store 这类参数）。
//
// Enter 有两种含义，同一个键只能映射一个 Intent，所以由 **谁可用** 决定映射哪一个：
// 能提交就映射提交，否则映射继续；两个都不可用时映射一个禁用 Action，
// 让事件继续冒泡（输入框、按钮自己的默认行为还能接住）。
//
// **必须用 FocusScope 而不是 Focus**：unfocus() 会把焦点交给最近的 scope。
// 练习/考试切题时会收走输入框的焦点；若这里只是 Focus，焦点会落到路由的
// scope（在本 Shortcuts 之上），之后所有快捷键都会静默失效。
//
// 禁用的 Action 会让 ShortcutManager 返回 ignored，事件继续冒泡——
// 所以批量模式/未作答时按 Enter 不会挡住输入框或按钮自己的默认行为。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

import 'enabled_callback_action.dart';
import 'submit_answer_intent.dart';

class PageStepShortcuts extends StatelessWidget {
  const PageStepShortcuts({
    super.key,
    required this.canPrevious,
    required this.canNext,
    required this.onPrevious,
    required this.onNext,
    this.canSubmit = false,
    this.onSubmit,
    this.canContinue = false,
    this.onContinue,
    required this.child,
  });

  final bool canPrevious;
  final bool canNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// 当前题是否满足「作答」条件。只在 [onSubmit] 非空时有意义。
  final bool canSubmit;

  /// 为 null 时不映射 Enter（考试没有单题提交）。
  final VoidCallback? onSubmit;

  /// 已判定、可以「继续/完成」。
  ///
  /// 与 [canSubmit] 互斥：能提交时 Enter 一定是提交，不会有人在同一刻
  /// 既想交这一题又想继续下一题。
  final bool canContinue;

  /// 为 null 时不映射「继续」（考试没有这个动作）。
  final VoidCallback? onContinue;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final submit = onSubmit;
    final continueNext = onContinue;
    final Intent? primaryIntent;
    if (submit != null && canSubmit) {
      primaryIntent = const SubmitAnswerIntent();
    } else if (continueNext != null && canContinue) {
      primaryIntent = const _ContinueIntent();
    } else if (submit != null) {
      // 两个都不可用：映射一个禁用的 Action，按键继续冒泡
      primaryIntent = const SubmitAnswerIntent();
    } else if (continueNext != null) {
      primaryIntent = const _ContinueIntent();
    } else {
      primaryIntent = null;
    }

    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        AppShortcuts.previousQuestion: const _PreviousQuestionIntent(),
        AppShortcuts.nextQuestion: const _NextQuestionIntent(),
        if (primaryIntent != null) ...<ShortcutActivator, Intent>{
          AppShortcuts.submitAnswer: primaryIntent,
          AppShortcuts.submitAnswerNumpad: primaryIntent,
        },
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _PreviousQuestionIntent:
              EnabledCallbackAction<_PreviousQuestionIntent>(
                enabled: canPrevious,
                onInvoke: (_) => onPrevious(),
              ),
          _NextQuestionIntent: EnabledCallbackAction<_NextQuestionIntent>(
            enabled: canNext,
            onInvoke: (_) => onNext(),
          ),
          if (submit != null)
            SubmitAnswerIntent: EnabledCallbackAction<SubmitAnswerIntent>(
              enabled: canSubmit,
              onInvoke: (_) => submit(),
            ),
          if (continueNext != null)
            _ContinueIntent: EnabledCallbackAction<_ContinueIntent>(
              enabled: canContinue,
              onInvoke: (_) => continueNext(),
            ),
        },
        child: FocusScope(autofocus: true, child: child),
      ),
    );
  }
}

class _PreviousQuestionIntent extends Intent {
  const _PreviousQuestionIntent();
}

class _NextQuestionIntent extends Intent {
  const _NextQuestionIntent();
}

class _ContinueIntent extends Intent {
  const _ContinueIntent();
}
