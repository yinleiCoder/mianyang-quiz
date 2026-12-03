// 登录设备管理（设置页子页，2026-12-02 / 0159）。
//
// 列表来自 list_my_devices()：客户端与网页端会话都在里面，当前设备由服务端
// 用 JWT 的 session_id 标出。点一行看详情；删除 = 删 auth.sessions 行，
// refresh token 级联失效，目标设备心跳发现后本地登出（分钟级）。
//
// 迁移未执行时 DeviceService 返回空并置 unsupported，这里显示“服务端尚未升级”，
// 不把空列表误当成“没有已登录设备”。

import 'dart:async';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:provider/provider.dart';
import 'package:mianyang_quiz/pages/settings/widgets/current_device_badge.dart';
import 'package:mianyang_quiz/pages/settings/widgets/device_detail_sheet.dart';
import 'package:mianyang_quiz/pages/settings/widgets/device_list_states.dart';
import 'package:mianyang_quiz/pages/settings/widgets/device_presentation.dart';

class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key});

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  late final DeviceService _service;
  late final AuthStore _auth;
  late Future<List<UserDevice>> _future;

  @override
  void initState() {
    super.initState();
    _service = context.read<DeviceService>();
    _auth = context.read<AuthStore>();
    _future = _service.listMine();
  }

  void _reload() {
    // 必须是块体：箭头写法会把赋值结果（Future）当成 setState 回调的返回值，
    // Flutter 会直接断言 "setState() callback argument returned a Future"。
    setState(() {
      _future = _service.listMine();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('登录设备管理')),
      body: SafeArea(
        child: FutureBuilder<List<UserDevice>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return buildDeviceErrorState(
                message: mapError(snapshot.error!).message,
                onRetry: _reload,
              );
            }
            if (_service.unsupported) {
              return buildDeviceUnsupportedState();
            }

            final devices = snapshot.data ?? const <UserDevice>[];
            if (devices.isEmpty) {
              return const EmptyState(
                title: '没有已登录设备',
                message: '登录记录会在下次同步时出现在这里。',
                showIllustration: false,
                icon: Icons.devices_other,
              );
            }

            return ListView(
              padding: EdgeInsets.all(AppMetrics.pagePadding.r),
              children: [
                Text(
                  '同一账号下已登录的设备。删除后该设备会被强制退出登录。',
                  style: AppTextStyles.caption(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: AppMetrics.gapLg.r),
                GroupedListCard(
                  children: [for (final device in devices) _tile(device)],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tile(UserDevice device) {
    final scheme = Theme.of(context).colorScheme;
    return EntryTile(
      carded: false,
      icon: devicePlatformIcon(device),
      label: deviceDisplayName(device),
      subtitle: deviceSubtitle(device),
      trailing: device.isCurrent
          ? const CurrentDeviceBadge()
          : Icon(
              Icons.chevron_right_rounded,
              size: 22.r,
              color: scheme.onSurfaceVariant,
            ),
      onTap: () => unawaited(_openDetail(device)),
    );
  }

  Future<void> _openDetail(UserDevice device) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      // 详情内容比默认的半屏上限略高（390 宽实测溢出 11px），允许按内容撑高。
      isScrollControlled: true,
      builder: (sheetContext) => DeviceDetailSheet(
        device: device,
        icon: devicePlatformIcon(device),
        onDelete: () {
          Navigator.of(sheetContext).pop();
          unawaited(_confirmDelete(device));
        },
      ),
    );
  }

  Future<void> _confirmDelete(UserDevice device) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除该设备？'),
        content: Text(
          device.isCurrent
              ? '这是当前设备。删除后会立即退出登录。'
              : '删除后，该设备会被强制退出登录（客户端约 1 分钟内生效；网页端最长约 1 小时）。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final revoked = await _service.revoke(device.sessionId);
      if (!mounted) return;
      if (!revoked) {
        _show('该设备已经下线');
        return;
      }
      if (device.isCurrent) {
        await _auth.signOut();
        return;
      }
      _reload();
      _show('已下线');
    } catch (error) {
      if (!mounted) return;
      _show('操作失败：${mapError(error).message}');
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
