// 练习页顶栏：退出按钮 + 进度条 + 计时 + 「7/20」计数。
//
// 进度条在最上方、退出按钮是一个不抢眼的 ×、计数只在右侧小字显示——
// 作答时用户主要看的是"还剩多少"的视觉长度，不是数字。
//
// 条是 M3 的细轨（4dp，见 AppMetrics.progressHeight）：旧版 14 的粗条读起来更像
// 一个"血条"，而 M3 的 LinearProgressIndicator 就是一条细线。
//
// 答题卡入口不在这里：2026-11-30 用户要求把它移到**底部操作区**（与收藏、作答同排）。
// 宽屏下答题卡仍常驻右侧（见 PracticeLayout），不需要额外按钮。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/practice/state/practice_runner.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_timer.dart';

class PracticeTopBar extends StatelessWidget {
  const PracticeTopBar({
    super.key,
    required this.answered,
    required this.total,
    required this.progress,
    required this.runner,
    required this.onExit,
  });

  /// 当前题号，**从 1 开始**（界面不显示 0/20 这种）。
  /// 「已做 / 总数」里的**已做数**——不是当前题号：答题卡能跳着做，
  /// 显示题号会出现"第 3 题 / 共 20"却已经做了 8 道这种自相矛盾的读数。
  final int answered;
  final int total;

  /// 0~1，已作答占比（不是"看到第几题"——这样进度条只在真正完成时走满）。
  final double progress;

  /// 计时的事实来源。计时器要能暂停，而暂停状态在 Runner 里（见 PracticeRunner）——
  /// 所以这里传整个 runner，而不是一个 startedAt 快照。
  final PracticeRunner runner;

  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        // 极窄屏（320）：计数、计时、退出/草稿纸两个图标（顺序练习还多一枚「不计分」
        // 小标）挤不进同一行。进度条已经表达完成度，计数答题卡里也有，
        // 所以窄屏藏计数——与考试页顶栏同一条。
        final showCount = constraints.maxWidth >= 360;
        return Row(
          children: [
            Semantics(
              container: true,
              child: IconButton(
                onPressed: onExit,
                icon: Icon(Icons.close, size: 24.r),
                color: theme.colorScheme.onSurfaceVariant,
                tooltip: '退出练习',
              ),
            ),
            // 不计分的那一轮（课堂讲练 / 顺序练习）在这里挂一枚小标：学生答错一堆之后
            // 回头翻错题本找不到，会以为软件坏了——**在错的那一刻就告诉他这一轮不入库**。
            if (!runner.mode.countsTowardStats)
              const Padding(
                padding: EdgeInsets.only(right: AppMetrics.gapSm),
                child: DuoChip(
                  label: '不计分',
                  tone: DuoChipTone.neutral,
                  dense: true,
                ),
              ),
            Expanded(child: DuoProgressBar(value: progress)),
            if (showCount)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppMetrics.gapMd,
                ),
                child: Text(
                  '$answered/$total',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            // 计时在题号**右侧**：左侧留给"还剩多少"（进度条 + 计数），
            // 时间属于"已经过去"的信息，跟它们分开摆不容易读串。
            // 它同时是暂停按钮——学生接电话、被叫走时点一下，那段时间不走进任何用时。
            //
            // 右边留一口气：宽屏时右边紧挨着答题卡栏的竖分割线（PracticeLayout），
            // 不留白数字就贴上去——与考试页同一条（学生反馈的是考试页）。
            Padding(
              padding: const EdgeInsets.only(right: AppMetrics.gapMd),
              child: PracticeTimer(runner: runner),
            ),
            // 草稿纸：演算用。按钮自己按题号保管笔迹（见 ScratchPadButton）。
            // key 必须稳定：切题重建顶栏时不换 State，笔迹表才不会丢。
            ScratchPadButton(
              key: const ValueKey('scratch-pad-button'),
              questionKey: runner.current.item.questionId,
            ),
          ],
        );
      },
    );
  }
}
