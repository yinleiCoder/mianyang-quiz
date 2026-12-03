// 设备详情半屏：名称 / 类型 / 版本 / 首次登录 / 最近活跃 / IP + 删除。
//
// 删除动作由页面处理（确认框、当前设备登出、刷新列表都在 DevicesPage），
// 这里只把用户点的那一下回调出去。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/settings/widgets/current_device_badge.dart';

class DeviceDetailSheet extends StatelessWidget {
  const DeviceDetailSheet({
    super.key,
    required this.device,
    required this.icon,
    required this.onDelete,
  });

  final UserDevice device;
  final IconData icon;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = device.deviceName.isEmpty ? '未知设备' : device.deviceName;

    return SafeArea(
      // 矮屏/横屏时详情比可用高度高：允许滚动，别让 Column 溢出。
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppMetrics.gapLg.r,
          0,
          AppMetrics.gapLg.r,
          AppMetrics.gapXl.r,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44.r,
                  height: 44.r,
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: scheme.onSecondaryContainer),
                ),
                SizedBox(width: AppMetrics.gapMd.r),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: theme.textTheme.titleLarge),
                      if (device.isCurrent) ...[
                        SizedBox(height: AppMetrics.gapXs.r),
                        const CurrentDeviceBadge(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: AppMetrics.gapLg.r),
            GroupedListCard(
              children: [
                _InfoRow(
                  label: '设备类型',
                  value: device.platform.isEmpty ? '未知' : device.platform,
                ),
                _InfoRow(
                  label: 'App 版本',
                  value: device.appVersion.isEmpty ? '未知' : device.appVersion,
                ),
                _InfoRow(
                  label: '首次登录',
                  value: _orUnknown(Formatters.dateTime(device.createdAt)),
                ),
                _InfoRow(
                  label: '最近活跃',
                  value: _orUnknown(Formatters.relative(device.lastSeenAt)),
                ),
                if (device.ip.isNotEmpty)
                  _InfoRow(label: 'IP 地址', value: device.ip),
              ],
            ),
            SizedBox(height: AppMetrics.gapXl.r),
            FilledButton.tonalIcon(
              onPressed: onDelete,
              style: FilledButton.styleFrom(foregroundColor: scheme.error),
              icon: const Icon(Icons.logout_rounded),
              label: Text(device.isCurrent ? '退出当前设备' : '删除该设备'),
            ),
            SizedBox(height: AppMetrics.gapSm.r),
            Text(
              '删除后该设备会被强制退出登录：客户端约 1 分钟内生效，网页端最长约 1 小时。',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption(context)
                  .copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  static String _orUnknown(String value) => value.isEmpty ? '未知' : value;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppMetrics.gapLg.r,
        vertical: AppMetrics.gapMd.r,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84.r,
            child: Text(
              label,
              style: AppTextStyles.caption(context)
                  .copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.body(context),
            ),
          ),
        ],
      ),
    );
  }
}
