// 教学工具箱目录页：四张卡、三张占位、倒计时能进子路由。
// 子路由用桩页面，不把真实倒计时页（带定时器）拖进这个测试。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/tools/tools_page.dart';
import 'package:mianyang_quiz/pages/tools/widgets/tool_card.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/values/values.dart';

void main() {
  testWidgets('展示四张工具卡，三张「敬请期待」', (tester) async {
    await _pump(tester);

    expect(find.text('教学工具箱'), findsOneWidget);
    expect(find.byType(ToolCard), findsNWidgets(4));
    expect(find.text('倒计时'), findsOneWidget);
    expect(find.text('随机点名'), findsOneWidget);
    expect(find.text('秒表计时'), findsOneWidget);
    expect(find.text('随机分组'), findsOneWidget);
    expect(find.text('敬请期待'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('点倒计时进入子路由', (tester) async {
    await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('tool-card-countdown')));
    await tester.pumpAndSettle();

    expect(find.text('倒计时页（桩）'), findsOneWidget);
  });

  testWidgets('窄屏 320：占位卡的徽章与「敬请期待」不打架', (tester) async {
    await _pump(tester, width: 320);

    expect(find.byType(ToolCard), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(WidgetTester tester, {double width = 390}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: AppRoutes.toolsPath,
    routes: [
      GoRoute(
        path: AppRoutes.toolsPath,
        builder: (context, state) => const ToolsPage(),
        routes: [
          GoRoute(
            path: 'countdown',
            builder: (context, state) => const Scaffold(body: Text('倒计时页（桩）')),
          ),
        ],
      ),
    ],
  );

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) =>
          MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}
