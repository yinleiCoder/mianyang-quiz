// 倒计时的操作区：预设时长 + 自定义 + 开始/暂停/继续/再来一次 + 重置。
//
// 预设与自定义只在 idle/finished 可选（运行/暂停中换时长会把剩时丢掉）。
// 主按钮与重置都走 DuoButton：自带防连点，异步/重复按下不会连发。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/tools/state/countdown_controller.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class CountdownControls extends StatelessWidget {
  const CountdownControls({
    super.key,
    required this.controller,
    required this.onCustom,
  });

  final CountdownController controller;
  final VoidCallback onCustom;

  ({String label, IconData icon}) get _primary => switch (controller.status) {
    CountdownStatus.idle => (label: '开始', icon: Icons.play_arrow_rounded),
    CountdownStatus.running => (label: '暂停', icon: Icons.pause_rounded),
    CountdownStatus.paused => (label: '继续', icon: Icons.play_arrow_rounded),
    CountdownStatus.finished => (label: '再来一次', icon: Icons.replay_rounded),
  };

  void _onPrimary() {
    switch (controller.status) {
      case CountdownStatus.idle:
      case CountdownStatus.paused:
        controller.start();
      case CountdownStatus.running:
        controller.pause();
      case CountdownStatus.finished:
        controller.restart();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSelect = controller.canSelect;
    final primary = _primary;

    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppMetrics.gapSm.r,
          runSpacing: AppMetrics.gapSm.r,
          children: [
            for (final preset in CountdownController.presets)
              ChoiceChip(
                label: Text('${preset.inMinutes} 分钟'),
                selected: controller.total == preset,
                onSelected: canSelect ? (_) => controller.select(preset) : null,
              ),
            ActionChip(
              avatar: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('自定义'),
              onPressed: canSelect ? onCustom : null,
            ),
          ],
        ),
        SizedBox(height: AppMetrics.gapXl.r),
        Row(
          children: [
            Expanded(
              child: DuoButton(
                key: const ValueKey('countdown-primary'),
                label: primary.label,
                icon: primary.icon,
                onPressed: _onPrimary,
              ),
            ),
            SizedBox(width: AppMetrics.gapMd.r),
            DuoButton(
              key: const ValueKey('countdown-reset'),
              label: '重置',
              variant: DuoButtonVariant.outline,
              compact: true,
              expand: false,
              onPressed: controller.status == CountdownStatus.idle
                  ? null
                  : controller.reset,
            ),
          ],
        ),
        SizedBox(height: AppMetrics.gapSm.r),
        Text(
          '上课时可点右上角全屏投影',
          style: AppTextStyles.caption(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
