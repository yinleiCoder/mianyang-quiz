// 题库分页条：页码输入框的跳转、钳位、同步，以及窄屏降级不溢出。
//
// 为什么值得测：跳页是"输入 → 解析 → 钳位 → 取数"的一条链，任何一环松动都会
// 表现为"点了没反应"或"跳到不存在的页"；窄屏降级则是排版红线（RenderFlex 溢出）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/bank/widgets/bank_pager.dart';
import 'package:mianyang_quiz/values/values.dart';

void main() {
  testWidgets('输入页码回车跳到该页', (tester) async {
    final calls = <int>[];
    await _pump(tester, page: 2, onGoToPage: calls.add);

    await tester.enterText(find.byType(TextField), '3');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(calls, [3]);
    expect(_fieldText(tester), '3');
  });

  testWidgets('超出末页钳到末页，小于 1 钳到第 1 页', (tester) async {
    final calls = <int>[];
    // 95 条、每页 10 → 共 10 页
    await _pump(tester, page: 2, total: 95, onGoToPage: calls.add);

    await tester.enterText(find.byType(TextField), '999');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(calls, [10]);
    expect(_fieldText(tester), '10');

    await tester.enterText(find.byType(TextField), '0');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(calls, [10, 1]);
    expect(_fieldText(tester), '1');
  });

  testWidgets('输入当前页不重复请求；空输入恢复当前页', (tester) async {
    final calls = <int>[];
    await _pump(tester, page: 3, onGoToPage: calls.add);

    await tester.enterText(find.byType(TextField), '3');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(calls, isEmpty);

    await tester.enterText(find.byType(TextField), '');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(calls, isEmpty);
    expect(_fieldText(tester), '3');
  });

  testWidgets('输入框过滤非数字', (tester) async {
    await _pump(tester, page: 1, onGoToPage: (_) {});
    await tester.enterText(find.byType(TextField), '1a2');
    await tester.pump();
    expect(_fieldText(tester), '12');
  });

  testWidgets('页面变化后输入框同步显示新页码', (tester) async {
    await _pump(tester, page: 2, onGoToPage: (_) {});
    await tester.enterText(find.byType(TextField), '5');
    await tester.pump();
    expect(_fieldText(tester), '5');

    // 不提交，直接由页面翻页重建：输入框必须回到"现在的页"
    await _pump(tester, page: 4, onGoToPage: (_) {});
    expect(_fieldText(tester), '4');
  });

  testWidgets('手机宽度（390/320）用图标按钮，不溢出', (tester) async {
    await _pump(tester, page: 2, onGoToPage: (_) {});
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('上一页'), findsOneWidget);
    expect(find.text('上一页'), findsNothing);

    await _pump(
      tester,
      page: 2,
      onGoToPage: (_) {},
      size: const Size(320, 640),
    );
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('上一页'), findsOneWidget);
  });

  testWidgets('桌面宽度用文字按钮，点击翻页', (tester) async {
    final calls = <int>[];
    await _pump(
      tester,
      page: 2,
      onGoToPage: calls.add,
      size: const Size(1280, 800),
      desktop: true,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('上一页'), findsOneWidget);
    expect(find.text('下一页'), findsOneWidget);

    await tester.tap(find.text('下一页'));
    expect(calls, [3]);
  });
}

String _fieldText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

/// 桌面端关闭缩放（与 bootstrap 的 `_configureScreenScaling` 同义）。
bool _noScale() => false;

Future<void> _pump(
  WidgetTester tester, {
  required int page,
  required ValueChanged<int> onGoToPage,
  int total = 100,
  int pageSize = 10,
  Size size = const Size(390, 844),
  bool desktop = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      // 桌面端关掉线性缩放，看到的才是真实像素（与 bank_pages_test 同一条）
      enableScaleWH: desktop ? _noScale : null,
      enableScaleText: desktop ? _noScale : null,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppMetrics.pagePadding,
            ),
            child: BankPager(
              page: page,
              pageSize: pageSize,
              total: total,
              onGoToPage: onGoToPage,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}
