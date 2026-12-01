// 登录后主界面的全局快捷键：Ctrl+D 开始练习、Ctrl+E 参加考试。
//
// 挂在 AppShell（五个分支的公共壳）上，所以首页/题库/记录/我的等 tab 都生效；
// 练习/考试/组卷是根 Navigator 上的全屏路由，壳不在它们的焦点链里，自然不会触发。
//
// 用 FocusScope 而不是 Focus：分支页里的输入框失焦后，焦点会落回最近的 scope；
// FocusScope 保证这个 scope 仍在 Shortcuts 之下。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

class ShellShortcuts extends StatelessWidget {
  const ShellShortcuts({
    super.key,
    required this.onStartPractice,
    required this.onTakeExam,
    required this.child,
  });

  final VoidCallback onStartPractice;
  final VoidCallback onTakeExam;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        AppShortcuts.startPractice: _StartPracticeIntent(),
        AppShortcuts.takeExam: _TakeExamIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _StartPracticeIntent: CallbackAction<_StartPracticeIntent>(
            onInvoke: (_) {
              onStartPractice();
              return null;
            },
          ),
          _TakeExamIntent: CallbackAction<_TakeExamIntent>(
            onInvoke: (_) {
              onTakeExam();
              return null;
            },
          ),
        },
        child: FocusScope(autofocus: true, child: child),
      ),
    );
  }
}

class _StartPracticeIntent extends Intent {
  const _StartPracticeIntent();
}

class _TakeExamIntent extends Intent {
  const _TakeExamIntent();
}
