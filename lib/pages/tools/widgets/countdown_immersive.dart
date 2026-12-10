// 全屏投影形态：只剩大号时间与三颗按钮，给教室投影/大屏用。
//
// 返回键由页面的 PopScope 接管：先退出全屏，再退页面。这里只提供"退出"按钮。
//
// 相邻 IconButton 的 Tooltip 必须各自包 Semantics(container: true)：
// Windows 无障碍桥会把相邻气泡并成一个（flutter/flutter#197194）。

import 'dart:math' as math;

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/tools/state/countdown_controller.dart';
import 'package:mianyang_quiz/pages/tools/widgets/countdown_dial.dart';
import 'package:mianyang_quiz/values/values.dart';

class CountdownImmersive extends StatelessWidget {
  const CountdownImmersive({
    super.key,
    required this.controller,
    required this.onExit,
  });

  final CountdownController controller;
  final VoidCallback onExit;

  void _toggle() {
    if (controller.isRunning) {
      controller.pause();
    } else if (controller.status == CountdownStatus.finished) {
      controller.restart();
    } else {
      controller.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final dialSize = math
                .min(constraints.maxWidth, constraints.maxHeight * 0.78)
                .clamp(160.0, 720.0)
                .toDouble();
            final iconSize = (dialSize * 0.09).clamp(28.0, 56.0).toDouble();

            return Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: CountdownDial(
                          controller: controller,
                          size: dialSize,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _iconButton(
                          icon: controller.isRunning
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          tooltip: controller.isRunning ? '暂停' : '开始/继续',
                          onPressed: _toggle,
                          size: iconSize,
                        ),
                        SizedBox(width: AppMetrics.gapXl.r),
                        _iconButton(
                          icon: Icons.replay_rounded,
                          tooltip: '重置',
                          size: iconSize,
                          onPressed: controller.status == CountdownStatus.idle
                              ? null
                              : controller.reset,
                        ),
                      ],
                    ),
                    SizedBox(height: AppMetrics.gapLg.r),
                  ],
                ),
                Positioned(
                  top: AppMetrics.gapSm.r,
                  right: AppMetrics.gapSm.r,
                  child: _iconButton(
                    icon: Icons.fullscreen_exit_rounded,
                    tooltip: '退出全屏',
                    onPressed: onExit,
                    size: (iconSize * 0.8).clamp(24.0, 48.0).toDouble(),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    required double size,
  }) {
    return Semantics(
      container: true,
      child: IconButton.filledTonal(
        icon: Icon(icon, size: size),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }
}
