// 草稿画板：画一笔、撤销/重做/清空、单点成点、初始笔画不被改写、
// 多指只认第一根、触控笔也能画；键盘 Esc / Ctrl+Z / Ctrl+Y / Delete。
//
// 画板没有可观察的"笔迹条数"接口，验证走 onChanged（它正是按题保存的入口）——
// 提交/撤销/重做/清空时必须各回调一次，列表长度就是笔画数。

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

const _canvasKey = ValueKey('scratch-canvas');

void main() {
  testWidgets('拖动画一笔：onChanged 收到一笔，撤销可用', (tester) async {
    final changes = <List<ScratchStroke>>[];
    await _pumpBoard(tester, onChanged: changes.add);

    await _draw(tester);

    expect(changes, hasLength(1));
    expect(changes.last, hasLength(1));
    expect(changes.last.first.points.length, greaterThanOrEqualTo(2));
    expect(_iconButton(tester, Icons.undo_rounded).onPressed, isNotNull);
    expect(_iconButton(tester, Icons.redo_rounded).onPressed, isNull);
  });

  testWidgets('撤销后重做恢复；落新笔清空重做栈', (tester) async {
    final changes = <List<ScratchStroke>>[];
    await _pumpBoard(tester, onChanged: changes.add);
    await _draw(tester);

    await tester.tap(_tooltip('撤销', AppShortcuts.undoScratchHint));
    await tester.pump();
    expect(changes.last, isEmpty);
    expect(_iconButton(tester, Icons.undo_rounded).onPressed, isNull);
    expect(_iconButton(tester, Icons.redo_rounded).onPressed, isNotNull);

    await tester.tap(_tooltip('重做', AppShortcuts.redoScratchHint));
    await tester.pump();
    expect(changes.last, hasLength(1));

    await tester.tap(_tooltip('撤销', AppShortcuts.undoScratchHint));
    await tester.pump();
    // 撤销之后又画了一笔：重做栈被清掉
    await _draw(tester);
    expect(changes.last, hasLength(1));
    expect(_iconButton(tester, Icons.redo_rounded).onPressed, isNull);
  });

  testWidgets('清空把画布与撤销/重做栈都清掉', (tester) async {
    final changes = <List<ScratchStroke>>[];
    await _pumpBoard(tester, onChanged: changes.add);
    await _draw(tester);
    await tester.tap(_tooltip('撤销', AppShortcuts.undoScratchHint));
    await tester.pump();
    await tester.tap(_tooltip('重做', AppShortcuts.redoScratchHint));
    await tester.pump();

    await tester.tap(_tooltip('清空', AppShortcuts.clearScratchHint));
    await tester.pump();
    expect(changes.last, isEmpty);
    expect(_iconButton(tester, Icons.undo_rounded).onPressed, isNull);
    expect(_iconButton(tester, Icons.redo_rounded).onPressed, isNull);
  });

  testWidgets('点一下不移动画成一个点', (tester) async {
    final changes = <List<ScratchStroke>>[];
    await _pumpBoard(tester, onChanged: changes.add);

    final center = tester.getCenter(find.byKey(_canvasKey));
    final gesture = await tester.startGesture(center);
    await gesture.up();
    await tester.pump();

    expect(changes, hasLength(1));
    expect(changes.last, hasLength(1));
    expect(changes.last.first.points, hasLength(1));
  });

  testWidgets('初始笔画保留且传入的列表不被画板改写', (tester) async {
    final initial = [
      const ScratchStroke(points: [Offset(10, 10), Offset(30, 30)], width: 3),
    ];
    final changes = <List<ScratchStroke>>[];
    await _pumpBoard(tester, initial: initial, onChanged: changes.add);

    expect(_iconButton(tester, Icons.undo_rounded).onPressed, isNotNull);

    await _draw(tester);
    expect(changes.last, hasLength(2));
    // 画板只在 commit 时换新列表，原始列表保持一笔
    expect(initial, hasLength(1));

    await tester.tap(_tooltip('撤销', AppShortcuts.undoScratchHint));
    await tester.pump();
    expect(changes.last, hasLength(1));
  });

  testWidgets('双指同时按下只画一笔（第一根指针独占）', (tester) async {
    final changes = <List<ScratchStroke>>[];
    await _pumpBoard(tester, onChanged: changes.add);

    final center = tester.getCenter(find.byKey(_canvasKey));
    final first = await tester.startGesture(center - const Offset(40, 0));
    final second = await tester.startGesture(center + const Offset(40, 0));
    await second.moveBy(const Offset(20, 10));
    await second.up();
    await first.moveBy(const Offset(20, 10));
    await first.up();
    await tester.pump();

    expect(changes, hasLength(1));
    expect(changes.last, hasLength(1));
  });

  testWidgets('触控笔也能画', (tester) async {
    final changes = <List<ScratchStroke>>[];
    await _pumpBoard(tester, onChanged: changes.add);

    final center = tester.getCenter(find.byKey(_canvasKey));
    final gesture = await tester.startGesture(
      center - const Offset(30, 0),
      kind: PointerDeviceKind.stylus,
    );
    await gesture.moveBy(const Offset(15, 10));
    await gesture.moveBy(const Offset(15, 10));
    await gesture.up();
    await tester.pump();

    expect(changes, hasLength(1));
    expect(changes.last, hasLength(1));
  });

  testWidgets('关闭按钮回调', (tester) async {
    var closed = 0;
    await _pumpBoard(tester, onChanged: (_) {}, onClose: () => closed++);
    await tester.tap(_tooltip('关闭草稿', AppShortcuts.closeScratchHint));
    expect(closed, 1);
  });

  testWidgets('键盘：Ctrl+Z 撤销、Ctrl+Y 重做、Delete 清空', (tester) async {
    final changes = <List<ScratchStroke>>[];
    await _pumpBoard(tester, onChanged: changes.add);
    await _draw(tester);

    await _pressCtrl(tester, LogicalKeyboardKey.keyZ);
    expect(changes.last, isEmpty, reason: 'Ctrl+Z 应撤销刚画的一笔');

    await _pressCtrl(tester, LogicalKeyboardKey.keyY);
    expect(changes.last, hasLength(1), reason: 'Ctrl+Y 应重做');

    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();
    expect(changes.last, isEmpty, reason: 'Delete 应清空');
  });

  testWidgets('键盘：Esc 关闭草稿', (tester) async {
    var closed = 0;
    await _pumpBoard(tester, onChanged: (_) {}, onClose: () => closed++);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();

    expect(closed, 1);
  });
}

Finder _tooltip(String label, String hint) =>
    find.byTooltip(AppShortcuts.withHint(label, hint));

Future<void> _pressCtrl(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
}

IconButton _iconButton(WidgetTester tester, IconData icon) =>
    tester.widget<IconButton>(find.widgetWithIcon(IconButton, icon));

Future<void> _draw(WidgetTester tester) async {
  final center = tester.getCenter(find.byKey(_canvasKey));
  final gesture = await tester.startGesture(center - const Offset(40, 0));
  await gesture.moveBy(const Offset(20, 10));
  await tester.pump();
  await gesture.moveBy(const Offset(20, 10));
  await gesture.up();
  await tester.pump();
}

Future<void> _pumpBoard(
  WidgetTester tester, {
  List<ScratchStroke> initial = const [],
  required ValueChanged<List<ScratchStroke>> onChanged,
  VoidCallback? onClose,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ScratchBoard(
            initial: initial,
            onChanged: onChanged,
            onClose: onClose ?? () {},
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}
