// 快捷键指南页：分组齐全、搜索按动作名/键位过滤、清空恢复。
//
// 为什么值得测：指南上写的键位一旦和 AppShortcuts 漂移，用户会按一个不存在的键；
// 搜索是这一页唯一的交互，筛错（找「撤销」却只剩空白）不会在 analyze 里露头。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/settings/shortcuts_page.dart';
import 'package:mianyang_quiz/pages/settings/widgets/shortcut_row.dart';
import 'package:mianyang_quiz/values/values.dart';

void main() {
  testWidgets('分组齐全，键帽与动作都在', (tester) async {
    await _pump(tester);

    expect(find.text('快捷键指南'), findsOneWidget);
    expect(find.text('推荐的快捷键'), findsOneWidget);
    expect(find.text('通用'), findsOneWidget);
    expect(find.text('刷题与考试'), findsOneWidget);
    expect(find.text('草稿纸'), findsOneWidget);
    expect(find.text('开始一次练习'), findsWidgets);
    // 键位来自 AppShortcuts，指南与 tooltip 同一份：F4/F5 各一行；
    // Ctrl 出现在 Ctrl+D / Ctrl+E / Ctrl+Z / Ctrl+Y 四处，分开画键帽
    expect(find.text('F4'), findsOneWidget);
    expect(find.text('F5'), findsOneWidget);
    expect(find.text('Ctrl'), findsNWidgets(6));
    expect(find.text('Z'), findsOneWidget);
    expect(find.text('Y'), findsOneWidget);
  });

  testWidgets('搜索按动作名与键位过滤，清空后恢复', (tester) async {
    await _pump(tester);

    await tester.enterText(find.byType(TextField), '撤销');
    await tester.pump();

    expect(find.text('搜索结果'), findsOneWidget);
    // 「撤销」同时命中「撤销」这一行与「清空」的说明（整张清空，不可撤销）
    expect(find.text('共 2 条'), findsOneWidget);
    expect(find.widgetWithText(ShortcutRow, '撤销'), findsOneWidget);
    expect(find.widgetWithText(ShortcutRow, '清空'), findsOneWidget);
    expect(find.widgetWithText(ShortcutRow, '上一题'), findsNothing);

    // 键位里的 `+` 不参与匹配：ctrlz 也能找到 Ctrl+Z
    await tester.enterText(find.byType(TextField), 'ctrlz');
    await tester.pump();
    expect(find.text('共 1 条'), findsOneWidget);
    expect(find.widgetWithText(ShortcutRow, '撤销'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '没有这个键');
    await tester.pump();
    expect(find.text('没有匹配的快捷方式'), findsOneWidget);

    await tester.tap(find.byTooltip('清除搜索'));
    await tester.pump();
    expect(find.text('推荐的快捷键'), findsOneWidget);
    expect(find.text('草稿纸'), findsOneWidget);
  });
}

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) =>
          MaterialApp(theme: AppTheme.light(), home: const ShortcutsPage()),
    ),
  );
  await tester.pump();
}
