// SyncedPageView：滑动 ↔ 外部 index 的双向同步。
//
// 钉住五件事：
//   · 初始页正确；
//   · 用户滑动后回调目标页；
//   · 外部改 index（答题卡跳转/自动跳题）会动画到新页，且**不产生 onPageChanged**
//     —— 中间页绝不写回 runner（答题卡高亮闪动的根因）；
//   · 快速连续外部跳转不丢新目标；
//   · 拖动/按住打断程序化动画后，父层 index 与 PageView 的实际页号一致；
//   · **鼠标拖动也能翻页**：Windows 桌面端默认把鼠标排除在拖拽设备外。

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

/// 有状态的父层 harness：onPageChanged 真的写回 index，和 runner 的用法一致。
class _Harness {
  final index = ValueNotifier<int>(0);
  final changes = <int>[];
  int settled = 0;

  Widget build() => MaterialApp(
    home: Scaffold(
      body: ValueListenableBuilder<int>(
        valueListenable: index,
        builder: (context, value, _) => SyncedPageView(
          index: value,
          itemCount: 7,
          itemBuilder: (context, i) => Center(child: Text('第 $i 页')),
          onPageChanged: (page) {
            changes.add(page);
            index.value = page;
          },
          onSettled: () => settled++,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('初始页、滑动回调', (tester) async {
    final harness = _Harness();
    await tester.pumpWidget(harness.build());
    expect(find.text('第 0 页'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(harness.changes, [1], reason: '左滑一页应回调 1');
    expect(harness.index.value, 1);
    expect(find.text('第 1 页'), findsOneWidget);
  });

  testWidgets('程序化跳远页：中间页不回调，停稳只通知一次 onSettled', (tester) async {
    final harness = _Harness();
    await tester.pumpWidget(harness.build());

    harness.index.value = 6;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(harness.changes, isEmpty, reason: '动画中的中间页不能写回父层');
    expect(harness.index.value, 6);

    await tester.pumpAndSettle();
    expect(harness.changes, isEmpty, reason: '目标页也不该重复写回');
    expect(harness.settled, 1);
    expect(find.text('第 6 页'), findsOneWidget);
    expect(_pageOf(tester), 6);
  });

  testWidgets('快速连续外部跳转不丢新目标', (tester) async {
    final harness = _Harness();
    await tester.pumpWidget(harness.build());

    harness.index.value = 2;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    harness.index.value = 5;
    await tester.pumpAndSettle();

    expect(harness.index.value, 5);
    expect(harness.changes, isEmpty, reason: '旧目标 2 不能被写回');
    expect(_pageOf(tester), 5);
  });

  testWidgets('拖动打断程序化动画后，父层与 PageView 对齐', (tester) async {
    final harness = _Harness();
    await tester.pumpWidget(harness.build());

    harness.index.value = 6;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    await tester.drag(find.byType(PageView), const Offset(300, 0));
    await tester.pumpAndSettle();

    final page = _pageOf(tester);
    expect(harness.index.value, page, reason: 'runner 必须跟着用户实际落到的页');
    expect(harness.index.value, isNot(6), reason: '用户的手势优先于程序化目标');
  });

  testWidgets('按住打断程序化动画后，父层与 PageView 对齐', (tester) async {
    final harness = _Harness();
    await tester.pumpWidget(harness.build());

    harness.index.value = 6;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(harness.index.value, _pageOf(tester));
    expect(harness.settled, greaterThanOrEqualTo(1));
  });

  testWidgets('鼠标拖动也能翻页（Windows 桌面端）', (tester) async {
    final harness = _Harness();
    await tester.pumpWidget(harness.build());
    await tester.pump();

    // 默认的 tester.drag 是 touch；这里明确用 mouse，钉住"鼠标也算拖拽设备"
    await tester.drag(
      find.byType(PageView),
      const Offset(-400, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();

    expect(harness.changes, [1], reason: '鼠标左拖一页应回调 1');
  });
}

int _pageOf(WidgetTester tester) => tester
    .widget<PageView>(find.byType(PageView))
    .controller!
    .page!
    .round();
