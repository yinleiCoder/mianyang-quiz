// 设置页：外观 / 题库分页数 / 练习偏好 / 学习计划 / 提醒 / 账号与安全。
//
// 2026-11-30 新建。入口在首页 AppBar 与「我的」AppBar 的右上角。
// 原先散落在「我的 → 外观」「组卷页的三个开关」「练习页顶栏的设置」里的东西
// 全部收在这里，练习过程中不再出现设置入口（用户口径）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/settings/widgets/appearance_sheet.dart';
import 'package:mianyang_quiz/pages/settings/widgets/settings_bank_page_size_tile.dart';
import 'package:mianyang_quiz/pages/settings/widgets/settings_goal_tile.dart';
import 'package:mianyang_quiz/pages/settings/widgets/settings_pin_header_tile.dart';
import 'package:mianyang_quiz/pages/settings/widgets/settings_practice_group.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(AppMetrics.pagePadding.r),
          children: [
            const SectionHeader(title: '通用'),
            GroupedListCard(
              children: [
                EntryTile(
                  carded: false,
                  icon: Icons.palette_outlined,
                  label: '外观',
                  subtitle: '深色模式、主题色',
                  onTap: () => showAppearanceSheet(context),
                ),
                const SettingsBankPageSizeTile(),
                const SettingsPinHeaderTile(),
                EntryTile(
                  carded: false,
                  icon: Icons.keyboard_outlined,
                  label: '键盘快捷键',
                  subtitle: '查看全部快捷键',
                  onTap: () => safePush(context, AppRoutes.shortcutsPath),
                ),
              ],
            ),
            SizedBox(height: AppMetrics.gapXl.r),
            const SectionHeader(title: '练习偏好', subtitle: '只影响本机；考试不会打乱选项'),
            const SettingsPracticeGroup(),
            SizedBox(height: AppMetrics.gapXl.r),
            const SectionHeader(title: '学习计划', subtitle: '只用于首页进度与提醒，不参与统计或排行'),
            const GroupedListCard(children: [SettingsGoalTile()]),
            SizedBox(height: AppMetrics.gapXl.r),
            const SectionHeader(title: '提醒'),
            GroupedListCard(
              children: [
                EntryTile(
                  carded: false,
                  icon: Icons.notifications_outlined,
                  label: '学习提醒',
                  subtitle: '每天固定时间提醒你来练习',
                  onTap: () => safePush(context, AppRoutes.reminderPath),
                ),
              ],
            ),
            SizedBox(height: AppMetrics.gapXl.r),
            const SectionHeader(title: '账号与安全'),
            GroupedListCard(
              children: [
                EntryTile(
                  carded: false,
                  icon: Icons.devices_outlined,
                  label: '登录设备管理',
                  subtitle: '查看已登录的设备并下线',
                  onTap: () => safePush(context, AppRoutes.devicesPath),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
