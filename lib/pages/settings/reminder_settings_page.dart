// 学习提醒（设置页子页）：开关 + 每天提醒时间 + 测试通知。
//
// 2026-12-02 用户口径：只做本机系统通知（不改数据库、不接邮件/短信）。
// 平台限制见 notification_service.dart：目前只有 Android 可用；Windows 版
// 明确提示不支持，不放出"关了还会响"的假开关。
//
// 本页不持有状态：读 ReminderStore、调它的 setter（持久化与排期都在 Store 里）。

import 'dart:async';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/settings/widgets/reminder_cards.dart';
import 'package:provider/provider.dart';

class ReminderSettingsPage extends StatelessWidget {
  const ReminderSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ReminderStore>();

    return Scaffold(
      appBar: AppBar(title: const Text('学习提醒')),
      body: SafeArea(
        child: !store.ready
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: EdgeInsets.all(AppMetrics.pagePadding.r),
                children: [
                  if (!store.supported)
                    buildReminderUnsupportedCard(context)
                  else
                    _ReminderForm(store: store),
                ],
              ),
      ),
    );
  }
}

class _ReminderForm extends StatelessWidget {
  const _ReminderForm({required this.store});

  final ReminderStore store;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: '每日提醒'),
        GroupedListCard(
          children: [
            SwitchListTile(
              title: const Text('开启学习提醒'),
              subtitle: const Text('每天在设定的时间发一条系统通知'),
              value: store.enabled,
              onChanged: (value) => unawaited(_toggle(context, value)),
            ),
            EntryTile(
              carded: false,
              icon: Icons.schedule_outlined,
              label: '提醒时间',
              subtitle: _timeLabel(store.hour, store.minute),
              onTap: () => unawaited(_pickTime(context)),
            ),
          ],
        ),
        if (store.permissionDenied) ...[
          SizedBox(height: AppMetrics.gapMd.r),
          buildReminderPermissionDeniedCard(context),
        ],
        SizedBox(height: AppMetrics.gapLg.r),
        OutlinedButton.icon(
          onPressed: () async {
            await store.sendTest();
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('已发送测试提醒；没看到请检查系统通知权限')),
            );
          },
          icon: const Icon(Icons.notifications_active_outlined),
          label: const Text('发送测试提醒'),
        ),
        SizedBox(height: AppMetrics.gapLg.r),
        Text(
          '提醒由本机系统调度，不经过服务器；App 没在运行也能收到。\n'
          '小米/华为/OPPO/vivo 等系统若限制了后台运行，可能收不到提醒——'
          '请把本应用加入「自启动/后台运行」白名单并关闭电池优化。\n'
          '卸载或清除本应用数据后，提醒设置会一并消失。',
          style: AppTextStyles.caption(context)
              .copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Future<void> _toggle(BuildContext context, bool value) async {
    final ok = await store.setEnabled(value);
    if (!context.mounted) return;
    if (!ok && value) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('需要通知权限'),
          content: const Text(
            '系统拒绝了通知权限，学习提醒无法发送。\n'
            '请到系统设置里允许「职教高考联盟」发送通知后再试。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('知道了'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: store.hour, minute: store.minute),
      helpText: '选择每天提醒时间',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null) return;
    await store.setTime(hour: picked.hour, minute: picked.minute);
  }

  String _timeLabel(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '每天 $h:$m';
  }
}
