// 首页入口宫格：390 两列、1280 三列，七个入口都在。
//
// 2026-12-10 用户口径：只有开始练习 / 参加考试保留熊猫插画，
// 其余入口改用 Material 图标；同一天新增「教学工具箱」，排在复习资料之后。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/pages/home/widgets/home_action_tile.dart';
import 'package:mianyang_quiz/pages/home/widgets/home_actions.dart';

void main() {
  testWidgets('窄屏 390：两列、七个入口', (tester) async {
    await _pump(tester, 390);

    expect(find.byType(HomeActionTile), findsNWidgets(7));
    expect(_columns(tester), 2);
    // 2026-12-01 用户口径：开始练习在最前，参加考试与 AI 学习路径交换位置。
    // 2026-12-10：教学工具箱插在复习资料之后。
    expect(
      tester
          .widgetList<HomeActionTile>(find.byType(HomeActionTile))
          .map((tile) => tile.label)
          .toList(),
      _labels,
    );
    for (final label in _labels) {
      expect(find.text(label), findsOneWidget);
    }

    final tiles = tester
        .widgetList<HomeActionTile>(find.byType(HomeActionTile))
        .toList();
    // 前两张是熊猫，其余五张是 Material 图标（互斥由构造函数的 assert 保证）。
    for (final tile in tiles.take(2)) {
      expect(tile.pandaAsset, isNotNull);
      expect(tile.icon, isNull);
    }
    for (final tile in tiles.skip(2)) {
      expect(tile.icon, isNotNull);
      expect(tile.pandaAsset, isNull);
    }

    expect(
      find.byKey(const ValueKey('home-action-start-practice')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('home-action-tools')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏 1280：三列、七个入口', (tester) async {
    await _pump(tester, 1280);

    expect(find.byType(HomeActionTile), findsNWidgets(7));
    expect(_columns(tester), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('窄屏 320：图标卡与标签都不溢出', (tester) async {
    await _pump(tester, 320);

    expect(find.byType(HomeActionTile), findsNWidgets(7));
    expect(_columns(tester), 2);
    expect(tester.takeException(), isNull);
  });
}

const _labels = ['开始练习', '参加考试', 'AI 学习路径', '复习资料', '教学工具箱', 'AI 答疑', '学情洞察'];

int _columns(WidgetTester tester) {
  final grid = tester.widget<SliverGrid>(find.byType(SliverGrid));
  final delegate =
      grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
  return delegate.crossAxisCount;
}

Future<void> _pump(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: CustomScrollView(slivers: [HomeActions()])),
      ),
    ),
  );
  await tester.pump();
}
