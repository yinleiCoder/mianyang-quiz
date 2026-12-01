// 未判定时的练习底部条：左侧辅助动作（收藏 / 报告 / 答题卡），
// 右侧「评论」+「作答」。
//
// 从 practice_bottom_bar.dart 拆出来：那个文件的职责是"选哪一条"，
// 这一条自己的排版放在这里，两者都不至于顶到 200 行。
//
// 2026-12-01：辅助动作改成图标按钮（插槽由 PracticeBottomBar 组装），
// 「作答」的 padding 收窄到 12；**按钮不再显示快捷键键帽**
// （用户口径：答题页按钮不要快捷键提示，快捷键仍可用，图例在答题卡里）。
//
// Tooltip 外面套 Semantics(container: true)：Windows 无障碍桥有一个已知问题——
// 相邻 Tooltip 的语义节点会并成一个，第二个气泡变成孤儿，
// 表现是 `Failed to update ui::AXTree ... will not be in the tree`。
// 每个 Tooltip 独立成容器就切断了合并（flutter/flutter#197194 的工作区）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class PracticeCheckBar extends StatelessWidget {
  const PracticeCheckBar({
    super.key,
    required this.enabled,
    required this.busy,
    required this.actions,
    required this.comment,
    required this.onCheck,
  });

  final bool enabled;
  final bool busy;

  /// 收藏 / 报告 / 答题卡（答题卡只在窄屏出现）。
  final List<Widget> actions;

  /// 评论按钮；null = 不显示（直接 pump 本组件的测试）。
  final Widget? comment;

  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppMetrics.pagePadding),
      child: Row(
        children: [
          ...actions,
          const Spacer(),
          ?comment,
          SizedBox(width: AppMetrics.gapSm.r),
          Semantics(
            container: true,
            child: Tooltip(
              message: '作答',
              child: DuoButton(
                label: '作答',
                icon: Icons.check,
                compact: true,
                expand: false,
                // 用户口径：默认 24 的水平内边距太大，占掉底部条空间
                padding: EdgeInsets.symmetric(horizontal: AppMetrics.gapMd.r),
                loading: busy,
                // 未作答时禁用：让"还不能作答"这件事从按钮状态上直接看出来
                onPressed: enabled && !busy ? onCheck : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
