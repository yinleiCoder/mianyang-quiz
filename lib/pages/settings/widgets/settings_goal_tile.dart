// 设置页「学习计划」组：今日目标题数入口。
//
// 目标存在服务端 profiles.daily_goal（0107），换设备也一致；这里只负责打开设置半屏。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/settings/widgets/study_goal_sheet.dart';
import 'package:provider/provider.dart';

class SettingsGoalTile extends StatelessWidget {
  const SettingsGoalTile({super.key});

  @override
  Widget build(BuildContext context) {
    final goal = context.select<CheckinStore, int>((store) => store.dailyGoal);

    return EntryTile(
      carded: false,
      icon: Icons.flag_outlined,
      label: '今日目标题数',
      subtitle: '每天 $goal 题 · 点击调整（5~200）',
      onTap: () => showStudyGoalSheet(context),
    );
  }
}
