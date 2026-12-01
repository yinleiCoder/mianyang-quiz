// 主界面快捷键的路由级行为：
//   · Ctrl+D 打开组卷页、Ctrl+E 打开考试页；
//   · 全屏路由（组卷/考试/练习）压上来之后，壳快捷键不再生效；
//   · 宽屏侧栏/窄屏 FAB 的 tooltip 带上快捷键。
//
// ⚠ safePush 的 350ms 去重与 400ms 分支等待用的是**真实墙钟**，fake clock
// 不会推进它。同一个测试文件里连续两次导航前必须真的等 400ms，
// 否则第二次会被静默吞掉，测试看似"没触发"，实际是去重。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/pages.dart';
import 'package:mianyang_quiz/pages/shell/widgets/app_bottom_nav.dart';
import 'package:mianyang_quiz/pages/shell/widgets/app_side_nav.dart';
import 'package:mianyang_quiz/pages/shell/widgets/nav_destinations.dart';
import 'package:mianyang_quiz/router/router.dart';

void main() {
  /// 与真实路由同构：五个分支挂在外壳下，组卷/考试是**壳之外**的整页。
  GoRouter buildRouter() => GoRouter(
    initialLocation: '/0',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          for (var i = 0; i < kNavDestinations.length; i++)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/$i',
                  builder: (context, state) => Text('页面 $i'),
                ),
              ],
            ),
        ],
      ),
      GoRoute(
        path: AppRoutes.composePath,
        builder: (context, state) => const Text('组卷页'),
      ),
      GoRoute(
        path: AppRoutes.examsPath,
        builder: (context, state) => const Text('考试页'),
      ),
    ],
  );

  Future<void> pumpAt(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        enableScaleWH: () => size.width < 900,
        enableScaleText: () => size.width < 900,
        builder: (context, child) =>
            MaterialApp.router(routerConfig: buildRouter()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pressCtrl(WidgetTester tester, LogicalKeyboardKey key) async {
    // 让上一次 safePush 的 350ms 去重窗口真正过去。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  testWidgets('Ctrl+D 打开组卷页（整页，不带壳）', (tester) async {
    await pumpAt(tester, const Size(1280, 800));

    await pressCtrl(tester, LogicalKeyboardKey.keyD);

    expect(find.text('组卷页'), findsOneWidget);
    expect(find.byType(AppSideNav), findsNothing);
    expect(find.byType(AppBottomNav), findsNothing);
  });

  testWidgets('Ctrl+E 打开考试页', (tester) async {
    await pumpAt(tester, const Size(1280, 800));

    await pressCtrl(tester, LogicalKeyboardKey.keyE);

    expect(find.text('考试页'), findsOneWidget);
  });

  testWidgets('全屏页压在上面时 Ctrl+E 不生效', (tester) async {
    await pumpAt(tester, const Size(1280, 800));
    await pressCtrl(tester, LogicalKeyboardKey.keyD);
    expect(find.text('组卷页'), findsOneWidget);

    await pressCtrl(tester, LogicalKeyboardKey.keyE);

    expect(find.text('考试页'), findsNothing, reason: '壳不在全屏页的焦点链里');
    expect(find.text('组卷页'), findsOneWidget);
  });

  testWidgets('宽屏侧栏快捷入口的 tooltip 带快捷键', (tester) async {
    await pumpAt(tester, const Size(1280, 800));

    expect(find.byTooltip('开始练习（Ctrl+D）'), findsOneWidget);
    expect(find.byTooltip('参加考试（Ctrl+E）'), findsOneWidget);
  });

  testWidgets('窄屏 FAB 的 tooltip 带 Ctrl+D', (tester) async {
    await pumpAt(tester, const Size(430, 900));

    expect(find.byTooltip('开始练习（Ctrl+D）'), findsOneWidget);
  });
}
