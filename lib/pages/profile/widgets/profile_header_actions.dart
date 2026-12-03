// 「我的」页头部右侧的两颗动作按钮：更换背景 / 设置。
//
// 2026-12-03 从 profile_sliver_header.dart 拆出：设置里开启「固定头部」后，头部
// 不再是 SliverAppBar，没有 actions 槽位，需要把同一套按钮叠在封面右上角。
// **两处必须用同一个组件**，否则按钮位置、转圈样式会慢慢长歪。
//
// 两颗相邻 Tooltip 各包一层 Semantics(container: true)：Windows 无障碍桥
// 会把相邻 Tooltip 的语义节点并成一个，第二个气泡变成孤儿
//（flutter/flutter#197194，与 practice_icon_action 同一处理）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

class ProfileHeaderActions extends StatelessWidget {
  const ProfileHeaderActions({
    super.key,
    required this.foreground,
    required this.uploading,
    required this.onPickBackground,
    required this.onSettings,
  });

  /// 图标颜色：展开/固定态压在封面上用白色，收起态是 onSurface。
  final Color foreground;

  /// 背景上传中：第一颗按钮换成转圈并禁用。
  final bool uploading;
  final VoidCallback onPickBackground;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          child: IconButton(
            tooltip: '更换背景',
            color: foreground,
            onPressed: uploading ? null : onPickBackground,
            icon: uploading
                ? SizedBox(
                    width: 20.r,
                    height: 20.r,
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      ),
                    ),
                  )
                : const Icon(Icons.photo_camera_back_outlined),
          ),
        ),
        Semantics(
          container: true,
          child: IconButton(
            tooltip: '设置',
            color: foreground,
            onPressed: onSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ),
      ],
    );
  }
}
