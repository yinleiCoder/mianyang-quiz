// 登录设备列表的两种非正常态：服务端未升级、加载失败。
//
// 用顶层函数而不是再建两个 StatefulWidget：它们只是 EmptyState 的一层参数适配，
// 没有状态，也没有可复用的身份。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

Widget buildDeviceUnsupportedState() {
  return const EmptyState(
    title: '服务端尚未升级',
    message: '登录设备管理需要先执行 0159 迁移，升级后这里会自动可用。',
    showIllustration: false,
    icon: Icons.cloud_off_outlined,
  );
}

Widget buildDeviceErrorState({
  required String message,
  required VoidCallback onRetry,
}) {
  return EmptyState(
    title: '设备列表加载失败',
    message: message,
    showIllustration: false,
    icon: Icons.error_outline,
    action: OutlinedButton.icon(
      onPressed: onRetry,
      icon: const Icon(Icons.refresh_rounded),
      label: const Text('重试'),
    ),
  );
}
