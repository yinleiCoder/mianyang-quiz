// 答题顶栏的「草稿纸」按钮：点开全屏画板，并按题目保存笔迹。
//
// **笔迹表由按钮自己持有**（而不是 stage）：它常驻顶栏、随答题页一起销毁，
// 正好等于「每题独立、会话内保留、离开答题页即清」的口径；
// 也避免往已经贴到 200 行上限的 PracticeStage 里再塞状态。
//
// 弹层打开期间作答可能自动跳到下一题，所以**打开那一刻就把题号记下来**，
// 之后写回的始终是那道题的草稿。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import 'scratch_overlay.dart';
import 'scratch_stroke.dart';

class ScratchPadButton extends StatefulWidget {
  const ScratchPadButton({super.key, required this.questionKey});

  /// 当前题目的稳定标识：练习传 question_id，考试传 paper_items.id
  /// （考试作答本来就按 paper_items.id 索引）。切题只换凭据，
  /// 不换按钮 State（调用方给稳定 key）。
  final String questionKey;

  @override
  State<ScratchPadButton> createState() => _ScratchPadButtonState();
}

class _ScratchPadButtonState extends State<ScratchPadButton> {
  /// 题号 → 笔画。只活在这个按钮的 State 里（会话级，不落盘）。
  final Map<String, List<ScratchStroke>> _strokes = {};

  /// 防双击：弹层路由还没推出来时第二次点击会叠两层。
  bool _opening = false;

  Future<void> _open() async {
    if (_opening) return;
    // 填空/主观题的键盘别压在弹层下面
    FocusManager.instance.primaryFocus?.unfocus();
    final questionKey = widget.questionKey;
    _opening = true;
    try {
      await showScratchBoard(
        context,
        initial: _strokes[questionKey] ?? const [],
        onChanged: (strokes) => _strokes[questionKey] = strokes,
      );
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Semantics container：Windows 无障碍桥的相邻 Tooltip 合并问题
    //（flutter/flutter#197194），顶栏有多枚带 tooltip 的图标按钮。
    return Semantics(
      container: true,
      child: IconButton(
        onPressed: _open,
        icon: Icon(Icons.edit_outlined, size: 22.r),
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        tooltip: '草稿纸',
      ),
    );
  }
}
