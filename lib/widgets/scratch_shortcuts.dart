// 草稿画板的键盘快捷键：Esc 关闭 / Ctrl+Z 撤销 / Ctrl+Y 重做 / Delete 清空。
//
// 与 PageStepShortcuts 同一套路：Shortcuts + Actions + FocusScope(autofocus)。
// 弹层是 showDialog 推出来的，它自己的 route scope 在更上层；autofocus 让本 scope
// 先拿到焦点，之后无论点工具栏还是画布，按键都仍然冒泡到这里。
//
// 撤销/重做/清空不可用时映射的是**禁用 Action**，事件继续冒泡——
// 不给它们塞"空操作回调"，那样按键会被悄悄吃掉。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

import 'enabled_callback_action.dart';

class ScratchShortcuts extends StatelessWidget {
  const ScratchShortcuts({
    super.key,
    required this.canUndo,
    required this.canRedo,
    required this.canClear,
    required this.onClose,
    required this.onUndo,
    required this.onRedo,
    required this.onClear,
    required this.child,
  });

  final bool canUndo;
  final bool canRedo;
  final bool canClear;
  final VoidCallback onClose;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onClear;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        AppShortcuts.closeScratch: const _CloseScratchIntent(),
        AppShortcuts.undoScratch: const _UndoScratchIntent(),
        AppShortcuts.redoScratch: const _RedoScratchIntent(),
        AppShortcuts.clearScratch: const _ClearScratchIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          // 关闭永远可用：纸上有没有笔画都能退出
          _CloseScratchIntent: CallbackAction<_CloseScratchIntent>(
            onInvoke: (_) {
              onClose();
              return null;
            },
          ),
          _UndoScratchIntent: EnabledCallbackAction<_UndoScratchIntent>(
            enabled: canUndo,
            onInvoke: (_) => onUndo(),
          ),
          _RedoScratchIntent: EnabledCallbackAction<_RedoScratchIntent>(
            enabled: canRedo,
            onInvoke: (_) => onRedo(),
          ),
          _ClearScratchIntent: EnabledCallbackAction<_ClearScratchIntent>(
            enabled: canClear,
            onInvoke: (_) => onClear(),
          ),
        },
        // FocusScope 而不是 Focus：见 page_step_shortcuts.dart 的同一条说明
        child: FocusScope(autofocus: true, child: child),
      ),
    );
  }
}

class _CloseScratchIntent extends Intent {
  const _CloseScratchIntent();
}

class _UndoScratchIntent extends Intent {
  const _UndoScratchIntent();
}

class _RedoScratchIntent extends Intent {
  const _RedoScratchIntent();
}

class _ClearScratchIntent extends Intent {
  const _ClearScratchIntent();
}
