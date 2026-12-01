// 练习记录一行的版式（2026-11-30 第二轮用户口径）：
//   · 已结束的「查看复盘」不再是一整颗描边按钮：无边框、无图标、更矮，
//     并与「共 N 题 · …」汇总**同一行**（原来单独占一行、右对齐）；
//   · 进行中的「继续练习」仍是主动作按钮，不受影响。
//
// 为什么值得测：这两条都是纯版式约定，analyze 不会报——只能渲染出来量位置。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/records/widgets/session_record_tile.dart';

void main() {
  testWidgets('已结束：查看复盘是无边框小字，与汇总同一行', (tester) async {
    await _pump(
      tester,
      PracticeSessionRecord(
        id: 's1',
        status: SessionStatus.submitted.wire,
        startedAt: DateTime(2026, 11, 30, 10),
        durationMs: 20 * 60 * 1000,
        totalCount: 100,
        answeredCount: 100,
        correctCount: 80,
      ),
    );

    final summary = find.textContaining('共 100 题');
    expect(summary, findsOneWidget);

    final reviewLabel = find.text('查看复盘');
    expect(reviewLabel, findsOneWidget);

    // 同一行：两者垂直中心重合（容差 1px）。
    expect(
      tester.getCenter(reviewLabel).dy,
      closeTo(tester.getCenter(summary).dy, 1),
    );

    // 纯文字：TextButton（无边框）、孩子只有文字（无图标），且比按钮矮。
    final buttonFinder = find.ancestor(
      of: reviewLabel,
      matching: find.byType(TextButton),
    );
    final button = tester.widget<TextButton>(buttonFinder);
    expect(button.child, isA<Text>());
    expect(tester.getSize(buttonFinder).height, lessThan(40));

    // 已结束的行没有「继续练习」。
    expect(find.text('继续练习'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('进行中：继续练习仍是主按钮，不出现查看复盘', (tester) async {
    await _pump(
      tester,
      PracticeSessionRecord(
        id: 's2',
        status: SessionStatus.active.wire,
        startedAt: DateTime(2026, 11, 30, 10),
        totalCount: 100,
        answeredCount: 30,
        correctCount: 20,
      ),
    );

    expect(find.text('继续练习'), findsOneWidget);
    expect(find.text('查看复盘'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(WidgetTester tester, PracticeSessionRecord record) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(AppMetrics.pagePadding),
            child: SessionRecordTile(
              record: record,
              onOpen: () {},
              onContinue: () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}
