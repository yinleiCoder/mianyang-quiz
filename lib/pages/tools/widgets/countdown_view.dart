// 倒计时页的常规布局：表盘 + 操作区。
//
// 单独成文件有两个原因：页面要同时管生命周期/常亮/全屏，塞在一起会超
// 200 行；另外横屏（矮窗口）要换成左右排布，这里的 LayoutBuilder 只服务这一件事。
//
// 全屏投影不用这个文件（见 countdown_immersive.dart）。

import 'dart:math' as math;

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/tools/state/countdown_controller.dart';
import 'package:mianyang_quiz/pages/tools/widgets/countdown_controls.dart';
import 'package:mianyang_quiz/pages/tools/widgets/countdown_dial.dart';
import 'package:mianyang_quiz/values/values.dart';

class CountdownView extends StatelessWidget {
  const CountdownView({
    super.key,
    required this.controller,
    required this.onCustom,
  });

  final CountdownController controller;
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final landscape = constraints.maxWidth > constraints.maxHeight;
        // 横屏用高度算、竖屏用宽度算；封顶 420，避免宽屏上表盘大到压住按钮。
        final raw = landscape
            ? constraints.maxHeight - AppMetrics.gapLg.r * 2
            : constraints.maxWidth * 0.8;
        final dialSize = math.max(120.0, math.min(420.0, raw));
        final dial = CountdownDial(controller: controller, size: dialSize);
        final controls = CountdownControls(
          controller: controller,
          onCustom: onCustom,
        );

        if (landscape) {
          return Row(
            children: [
              Expanded(child: Center(child: dial)),
              SizedBox(width: AppMetrics.gapXl.r),
              Expanded(
                child: SingleChildScrollView(child: Center(child: controls)),
              ),
            ],
          );
        }
        return Column(
          children: [
            Expanded(child: Center(child: dial)),
            SizedBox(height: AppMetrics.gapLg.r),
            controls,
          ],
        );
      },
    );
  }
}
