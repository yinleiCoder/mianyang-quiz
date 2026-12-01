// 进入练习页时随路由带的参数：会话快照 + 本轮模式。
//
// 为什么要把快照带过去：start_practice_session 已经返回了完整题面，
// 而 PracticePage 原来会再调一次 get_practice_session 拉同一份（跨境网络 0.4–1.5s）。
// 从「继续练习/深链」进来时没有快照，仍然由练习页自己取。
//
// 为什么模式也要带：服务端在 start 时还没登记 mode（客户端随后才 saveProgress），
// 所以快照里的 mode 可能是空的；页面必须以路由里的模式为准。
//
// 放 state/ 是因为它组合了 entity 的 PracticeSessionSnapshot 与 state 的 PracticeMode，
// 且 pages/compose 与 pages/practice 都能通过 state 桶引用它（跨页面模块不准互相 import）。

import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/state/practice_mode.dart';

class PracticeRouteArgs {
  const PracticeRouteArgs({required this.snapshot, required this.mode});

  final PracticeSessionSnapshot snapshot;
  final PracticeMode mode;
}
