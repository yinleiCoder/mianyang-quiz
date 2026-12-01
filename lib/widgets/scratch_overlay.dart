// 全屏草稿层的打开方式。
//
// 独立成文件只为两件事：画板本身（scratch_board.dart）专注交互；
// 「半透明纸面」这一层外观留在这一处，参考「做草稿」效果图——题目要能透出来。

import 'package:material_ui/material_ui.dart';
import 'scratch_board.dart';
import 'scratch_stroke.dart';

/// 打开全屏草稿画板。
///
/// [initial] 是这道题已有的笔画；画板每次变更都通过 [onChanged] 回传，
/// 调用方自行按题号保存。返回的 Future 在弹层关闭时完成。
Future<void> showScratchBoard(
  BuildContext context, {
  required List<ScratchStroke> initial,
  required ValueChanged<List<ScratchStroke>> onChanged,
}) {
  return showDialog<void>(
    context: context,
    // 纸面要铺到状态栏下面（参考图）；安全区由画板内部自己留
    useSafeArea: false,
    // 弹层自带一整块半透明纸面，背后的遮罩只会把题目压暗
    barrierColor: Colors.transparent,
    // 点空白处不关：工具条右侧有大片空位，误触概率太高。
    // 系统返回键仍然可以关（已提交的笔画通过 onChanged 保存过了）
    barrierDismissible: false,
    builder: (dialogContext) {
      final scheme = Theme.of(dialogContext).colorScheme;
      return Dialog.fullscreen(
        // 90% 不透明的纸面：题目还能隐约看见，深浅色主题都成立
        backgroundColor: scheme.surface.withValues(alpha: 0.90),
        child: ScratchBoard(
          initial: initial,
          onChanged: onChanged,
          onClose: () => Navigator.of(dialogContext).pop(),
        ),
      );
    },
  );
}
