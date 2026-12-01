// 练习页的快捷键适配器：把 Runner 的状态翻译成 PageStepShortcuts 需要的 bool。
//
// 放在练习模块内（共享层不允许出现 PracticeRunner）。启用条件必须与
// PracticeBottomBar 的按钮一致，否则会出现"按钮能点、Enter 没反应"：
//   · 「作答」= 未判定、已作答、不在提交/交卷在途；
//   · 「继续/完成」= 已判定（反馈条已经出来），不在交卷在途。
// 两者互斥，PageStepShortcuts 按可用性决定 Enter 是提交还是继续。
//
// bool 在构建时取值，所以本组件要放在 PracticeStage 的 ListenableBuilder 内，
// 每次 Runner 通知都拿到最新状态。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/practice/state/practice_runner.dart';

class PracticeShortcuts extends StatelessWidget {
  const PracticeShortcuts({
    super.key,
    required this.runner,
    required this.checking,
    required this.finishing,
    required this.onCheck,
    required this.onContinue,
    required this.child,
  });

  final PracticeRunner runner;

  /// 提交在途（PracticeStage._checking）。
  final bool checking;

  /// 交卷在途（PracticeStage._finishing）：末题的「完成」正在提交。
  final bool finishing;

  final VoidCallback onCheck;
  final VoidCallback onContinue;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final runtime = runner.current;
    // 反馈条只在即时模式出现；批量模式的右按钮是交卷，没有「继续」。
    final graded = runner.mode != PracticeMode.batch && runtime.isGraded;
    return PageStepShortcuts(
      canPrevious: !runner.isFirst,
      canNext: !runner.isLast,
      // 与 PracticeCheckBar 的「作答」按钮同口径：批量模式不单题提交；
      // 未作答 / 已判定 / 提交在途都不能再交。
      canSubmit:
          runner.mode != PracticeMode.batch &&
          !checking &&
          !runtime.isGraded &&
          runtime.isAnswered &&
          !runtime.submitting,
      // 与反馈条的「继续/完成」同口径：已判定，且没有正在交卷。
      canContinue: graded && !checking && !finishing,
      onPrevious: runner.retreat,
      onNext: runner.advance,
      onSubmit: onCheck,
      onContinue: onContinue,
      child: child,
    );
  }
}
