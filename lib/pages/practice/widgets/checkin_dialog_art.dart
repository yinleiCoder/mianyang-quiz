// 签到弹窗中央的插画（2026-12-01）。
//
// 签到前：兴奋熊猫（邀请用户点「Peng 一下」）；
// 签到成功：签到成功弹窗.json（小熊跳舞，**只播一次**，不是循环背景）。
// 两者用 AnimatedSwitcher 过渡，弹窗高度变化因此有动画而不是"啪"一下换图。
//
// 抽成单独文件的原因：checkin_prompt_dialog.dart 原本已 199 行，贴着 200 行红线。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class CheckinDialogArt extends StatelessWidget {
  const CheckinDialogArt({super.key, required this.done});

  /// false = 还没签到（显示熊猫）；true = 刚签到成功（播放 Lottie）。
  final bool done;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.medium,
      switchInCurve: AppMotion.standard,
      child: done
          ? AppLottie(
              key: const ValueKey('checkin-success-lottie'),
              asset: AppAnimations.checkinSuccess,
              width: 128.r,
              height: 128.r,
              repeat: false,
            )
          : AppPanda(
              key: const ValueKey('checkin-excited-panda'),
              asset: AppPandas.excited,
              size: 96.r,
            ),
    );
  }
}
