// 草稿纸按钮：开合全屏画板、按题独立保存、空白处点击不误关。
//
// 这个按钮就是"会话级草稿"的边界：笔迹表活在它的 State 里，切题不丢、
// 离开答题页（按钮销毁）即清。所以三条都要钉住。

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

const _canvasKey = ValueKey('scratch-canvas');

Finder get _closeButton => find.byTooltip(
  AppShortcuts.withHint('关闭草稿', AppShortcuts.closeScratchHint),
);

void main() {
  testWidgets('点笔打开全屏画板，X 关闭', (tester) async {
    await _pumpHost(tester);

    await tester.tap(find.byTooltip('草稿纸'));
    await tester.pumpAndSettle();
    expect(find.byKey(_canvasKey), findsOneWidget);
    expect(_closeButton, findsOneWidget);

    await tester.tap(_closeButton);
    await tester.pumpAndSettle();
    expect(find.byKey(_canvasKey), findsNothing);
    expect(find.byTooltip('草稿纸'), findsOneWidget);
  });

  testWidgets('草稿按题独立保存：切题看不到，切回来还在', (tester) async {
    final host = _HostKeys();
    await _pumpHost(tester, host: host);

    // q1 画一笔
    await tester.tap(find.byTooltip('草稿纸'));
    await tester.pumpAndSettle();
    await _draw(tester);
    expect(_undo(tester).onPressed, isNotNull);
    await tester.tap(_closeButton);
    await tester.pumpAndSettle();

    // 换到 q2：打开是白纸，撤销不可用
    host.setKey('q2');
    await tester.pump();
    await tester.tap(find.byTooltip('草稿纸'));
    await tester.pumpAndSettle();
    expect(_undo(tester).onPressed, isNull);
    await tester.tap(_closeButton);
    await tester.pumpAndSettle();

    // 切回 q1：那一笔还在
    host.setKey('q1');
    await tester.pump();
    await tester.tap(find.byTooltip('草稿纸'));
    await tester.pumpAndSettle();
    expect(_undo(tester).onPressed, isNotNull);

    // 撤销一次就回到白纸：重新打开不会把同一笔重复叠加
    await tester.tap(
      find.byTooltip(AppShortcuts.withHint('撤销', AppShortcuts.undoScratchHint)),
    );
    await tester.pump();
    expect(_undo(tester).onPressed, isNull);
  });

  testWidgets('工具条空白处点击不会关闭画板', (tester) async {
    await _pumpHost(tester);
    await tester.tap(find.byTooltip('草稿纸'));
    await tester.pumpAndSettle();

    await tester.tapAt(tester.getCenter(find.byType(ScratchToolbar)));
    await tester.pump();
    expect(_closeButton, findsOneWidget);
  });

  testWidgets('真实弹层里 Ctrl+Z 撤销、Esc 关闭（焦点在弹层里）', (tester) async {
    await _pumpHost(tester);
    await tester.tap(find.byTooltip('草稿纸'));
    await tester.pumpAndSettle();
    await _draw(tester);
    expect(_undo(tester).onPressed, isNotNull);

    // 弹层自己的 route scope 在更上层；快捷键必须仍能在这里接住
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(_undo(tester).onPressed, isNull, reason: 'Ctrl+Z 应撤销刚画的一笔');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(_canvasKey), findsNothing, reason: 'Esc 应关闭弹层');
  });
}

/// 可切换当前题号的宿主（模拟答题页切题重建顶栏）。
class _HostKeys {
  String value = 'q1';
  late StateSetter setState;

  void setKey(String key) => setState(() => value = key);
}

IconButton _undo(WidgetTester tester) => tester.widget<IconButton>(
  find.widgetWithIcon(IconButton, Icons.undo_rounded),
);

Future<void> _draw(WidgetTester tester) async {
  final center = tester.getCenter(find.byKey(_canvasKey));
  final gesture = await tester.startGesture(center);
  await gesture.moveBy(const Offset(30, 20));
  await gesture.moveBy(const Offset(30, 20));
  await gesture.up();
  await tester.pump();
}

Future<void> _pumpHost(WidgetTester tester, {_HostKeys? host}) async {
  final keys = host ?? _HostKeys();
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                keys.setState = setState;
                return ScratchPadButton(
                  // 稳定 key：切题重建时不换 State，笔迹表才留得住
                  key: const ValueKey('scratch-pad-button'),
                  questionKey: keys.value,
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}
