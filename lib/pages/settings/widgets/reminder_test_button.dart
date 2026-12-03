// 「发送测试提醒」按钮 + 结果说明。从 reminder_settings_page.dart 拆出来：
// 页面已经贴到行数上限，而权限/渠道/失败三种原因的解释又比较长。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';

class ReminderTestButton extends StatefulWidget {
  const ReminderTestButton({super.key, required this.store});

  final ReminderStore store;

  @override
  State<ReminderTestButton> createState() => _ReminderTestButtonState();
}

class _ReminderTestButtonState extends State<ReminderTestButton> {
  bool _testing = false;

  Future<void> _sendTest() async {
    if (_testing) return;
    setState(() => _testing = true);
    final result = await widget.store.sendTest();
    if (!mounted) return;
    setState(() => _testing = false);

    switch (result) {
      case TestReminderResult.sent:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已发送测试提醒。若几秒内没看到，请检查系统通知权限、免打扰与电池优化设置')),
        );
      case TestReminderResult.permissionDenied:
        await _showNotice(
          title: '通知权限未开启',
          message:
              '系统没有允许「职教高考联盟」发送通知，测试提醒发不出去。\n'
              '请到系统设置 → 应用 → 通知，允许本应用发送通知后再试。',
        );
      case TestReminderResult.channelDisabled:
        await _showNotice(
          title: '「学习提醒」通知被关闭',
          message:
              '应用级通知是开着的，但系统里「学习提醒」这个通知渠道被关成了「关闭」。\n'
              '请到系统设置 → 应用 → 通知 → 学习提醒，把该渠道重新打开。',
        );
      case TestReminderResult.unsupported:
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('当前平台不支持学习提醒')));
      case TestReminderResult.failed:
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('测试提醒发送失败，请稍后重试')));
    }
  }

  Future<void> _showNotice({required String title, required String message}) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      // 发送期间禁用：连续点会重复发（也挡住双击）
      onPressed: _testing ? null : _sendTest,
      icon: _testing
          ? SizedBox(
              width: 18.r,
              height: 18.r,
              child: const CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.notifications_active_outlined),
      label: Text(_testing ? '发送中…' : '发送测试提醒'),
    );
  }
}
