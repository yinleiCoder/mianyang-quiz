// 全局测试配置：所有 AppLottie 只显示首帧、不调度帧。
//
// 为什么必须有：加载/空状态/火苗都是**循环**动画，AnimationController 永远不 settle，
// 任何 `pumpAndSettle` 都会等到超时。这里在测试入口统一关掉播放；
// 需要验证动画状态的测试可以直接读 AppLottie 的参数（animate/grayscale），
// 不要为了单条测试把它重新打开。
import 'dart:async';

import 'package:mianyang_quiz/widgets/app_lottie.dart';
import 'package:mianyang_quiz/pages/home/widgets/checkin_today_circle.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppLottie.debugPauseAnimations = true;
  // 今日签到圆圈是无限呼吸动画；不暂停的话任何 pumpAndSettle 都会超时。
  CheckinTodayCircle.debugPauseAnimations = true;
  await testMain();
}
