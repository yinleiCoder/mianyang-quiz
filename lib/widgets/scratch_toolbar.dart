// 草稿画板顶栏：关闭 / 撤销 / 清空 / 重做（与参考图的四个图标同序）。
//
// 撤销与重做不可用时按钮置灰（M3 的禁用态），用户不用点一下才知道没得撤。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

class ScratchToolbar extends StatelessWidget {
  const ScratchToolbar({
    super.key,
    required this.canUndo,
    required this.canRedo,
    required this.canClear,
    required this.onClose,
    required this.onUndo,
    required this.onClear,
    required this.onRedo,
  });

  final bool canUndo;
  final bool canRedo;
  final bool canClear;
  final VoidCallback onClose;
  final VoidCallback onUndo;
  final VoidCallback onClear;
  final VoidCallback onRedo;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppMetrics.gapSm.r),
      child: Row(
        children: [
          IconButton(
            onPressed: onClose,
            icon: Icon(Icons.close, size: 24.r),
            color: color,
            tooltip: AppShortcuts.withHint(
              '关闭草稿',
              AppShortcuts.closeScratchHint,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: canUndo ? onUndo : null,
            icon: Icon(Icons.undo_rounded, size: 22.r),
            color: color,
            tooltip: AppShortcuts.withHint('撤销', AppShortcuts.undoScratchHint),
          ),
          IconButton(
            onPressed: canClear ? onClear : null,
            icon: Icon(Icons.delete_outline_rounded, size: 22.r),
            color: color,
            tooltip: AppShortcuts.withHint('清空', AppShortcuts.clearScratchHint),
          ),
          IconButton(
            onPressed: canRedo ? onRedo : null,
            icon: Icon(Icons.redo_rounded, size: 22.r),
            color: color,
            tooltip: AppShortcuts.withHint('重做', AppShortcuts.redoScratchHint),
          ),
        ],
      ),
    );
  }
}
