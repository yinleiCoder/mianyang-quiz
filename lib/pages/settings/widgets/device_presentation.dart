// 设备列表与详情的展示口径：名称兜底、平台图标、副标题。
//
// 单独成文件是为了让 devices_page 不超过 200 行；这些函数没有状态。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';

String deviceDisplayName(UserDevice device) =>
    device.deviceName.isEmpty ? '未知设备' : device.deviceName;

String deviceSubtitle(UserDevice device) {
  final platform = device.platform.isEmpty ? '未知平台' : device.platform;
  final seen = Formatters.relative(device.lastSeenAt);
  return seen.isEmpty ? platform : '$platform · 最近活跃 $seen';
}

IconData devicePlatformIcon(UserDevice device) {
  final platform = device.platform.toLowerCase();
  if (platform.contains('android')) return Icons.smartphone;
  if (platform.contains('windows')) return Icons.desktop_windows;
  if (platform.contains('ios') || platform.contains('iphone')) {
    return Icons.phone_iphone;
  }
  return Icons.language;
}
