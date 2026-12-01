// 外壳的徽章接线：把全局看板/更新状态读成两个数字，再交给 AppShell。
//
// 为什么单独一层而不是直接写进 AppShell：
//   · AppShell 的四个响应式测试都直接 pump 它、没有 Provider；把 select 塞进去
//     会让与徽章无关的测试全部报 ProviderNotFound；
//   · 徽章是"外壳的数据输入"，与外壳的布局/断点逻辑是两件事，分开更好读。
//
// DashboardStore 在交卷/退出练习后会刷新；UpdateStore 在启动检查后有结果。
// select 只在这两个值变化时重建外壳，不会因为别的 store 通知而重画整棵树。

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:provider/provider.dart';
import 'package:mianyang_quiz/pages/shell/app_shell.dart';

class BadgedAppShell extends StatelessWidget {
  const BadgedAppShell({super.key, required this.navigationShell});

  /// go_router 注入的分支导航器，原样交给 AppShell。
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final wrongCount = context.select<DashboardStore, int>(
      (store) => store.data?.wrongCount ?? 0,
    );
    final hasUpdate = context.select<UpdateStore, bool>(
      (store) => store.hasUpdate,
    );
    return AppShell(
      navigationShell: navigationShell,
      wrongCount: wrongCount,
      hasUpdate: hasUpdate,
    );
  }
}
