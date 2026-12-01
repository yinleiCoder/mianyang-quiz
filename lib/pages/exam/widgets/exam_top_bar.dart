// 考试页顶栏：退出按钮 + 进度条 + **倒计时** + 「7/20」计数 +（窄屏）答题卡入口。
//
// 与练习顶栏（PracticeTopBar）的差别只有一处，但很要紧：那里显示的是"已经花了多久"，
// 这里显示的是"还剩多久"，而且它是**这场考试里最重要的一行字**——所以它排在题号右边、
// 加粗、最后五分钟变红，并且到点会触发自动交卷（见 ExamTimer）。
//
// 退出按钮是 ×（同练习）：考试中途退出的代价比练习大得多，所以点它要过一道确认
// （见 ExamStage）。0144 起退出会暂停倒计时、作答也已同步到云端，确认框里两件事都写明。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_timer.dart';

class ExamTopBar extends StatelessWidget {
  const ExamTopBar({
    super.key,
    required this.answered,
    required this.total,
    required this.progress,
    required this.deadline,
    required this.onExit,
    required this.onExpired,
    required this.itemId,
    this.onOpenAnswerSheet,
    this.clock,
  });

  /// 当前题项 id（paper_items.id）：草稿纸按它保管笔迹（见 ScratchPadButton）。
  final String itemId;

  /// 当前题号，**从 1 开始**（界面不显示 0/20 这种）。
  /// 「已做/总数」里的已做数——不是当前题号（答题卡能跳着做）。
  final int answered;
  final int total;

  /// 0~1，已作答占比（不是"看到第几题"）。
  final double progress;

  final DateTime deadline;
  final VoidCallback onExit;

  /// 倒计时归零。页面据此自动交卷。
  final VoidCallback onExpired;

  /// 打开答题卡（窄屏传；宽屏为 null，因为答题卡常驻在右侧）。
  final VoidCallback? onOpenAnswerSheet;

  /// 测试注入的假时钟，透传给倒计时。
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        // 极窄屏（320）里「已做/总数」、倒计时和三个图标（退出/答题卡/草稿纸）
        // 放不进同一行。进度条已经表达了完成度，计数在答题卡里也有；
        // 而倒计时考试里最重要，所以窄屏藏计数、保倒计时。
        final showCount = constraints.maxWidth >= 360;
        return Row(
          children: [
            // 与答题卡按钮相邻：两颗 Tooltip 各包一层语义容器，避免 Windows
            // 无障碍桥把它们的节点合并（flutter/flutter#197194）。
            Semantics(
              container: true,
              child: IconButton(
                onPressed: onExit,
                icon: Icon(Icons.close, size: 24.r),
                color: theme.colorScheme.onSurfaceVariant,
                tooltip: '退出考试',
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
            // 右边留一口气：宽屏时它右边就是答题卡的那条竖分割线（ExamStage 的
            // VerticalDivider），不留白的话倒计时数字直接贴上去（学生反馈）。
            // 窄屏时右边是答题卡图标按钮，多这 12 也只是把图标往左挪一点，无害。
            Padding(
              padding: const EdgeInsets.only(right: AppMetrics.gapMd),
              child: ExamTimer(
                deadline: deadline,
                onExpired: onExpired,
                clock: clock,
              ),
            ),
            if (onOpenAnswerSheet != null)
              Semantics(
                container: true,
                child: IconButton(
                  onPressed: onOpenAnswerSheet,
                  icon: Icon(Icons.grid_view_rounded, size: 20.r),
                  color: theme.colorScheme.onSurfaceVariant,
                  tooltip: '答题卡',
                ),
              ),
            // 草稿纸固定在**最右**（答题卡按钮只在窄屏出现，宽屏时笔按钮自然接在计时器后）。
            // key 必须稳定：宽窄屏切换时答题卡按钮会消失，没有 key 会重建按钮、丢笔迹表。
            ScratchPadButton(
              key: const ValueKey('scratch-pad-button'),
              questionKey: itemId,
            ),
          ],
        );
      },
    );
  }
}
