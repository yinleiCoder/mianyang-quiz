// 结果页「练这些错题」的导航栈（2026-12-02 用户反馈）。
//
// 现场：第一次错题练习的结果页点「练这些错题」→ 练完 → 在新结果页点返回，
// 回到的是**上一次练习的结果**。成因是结果页 → 组卷页用的是普通 push，
// 旧结果页一直压在栈底；组卷页 → 练习页 → 新结果页又都是 pushReplacement，
// 于是新结果页下面正好是旧结果页。
//
// 口径：从结果页再开一轮练习时，当前结果页必须被替换掉（replace: true），
// 返回时回到进练习前那一页（这里是首页），而不是上一轮的结果。

import 'dart:async';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart' hide Block;
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/pages/practice/widgets/result_body.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('练这些错题替换当前结果页，返回不会回到上一次结果', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: AppRoutes.homePath,
      routes: [
        GoRoute(
          path: AppRoutes.homePath,
          builder: (context, state) => const Scaffold(body: Text('首页')),
        ),
        GoRoute(
          path: AppRoutes.composePath,
          builder: (context, state) => const Scaffold(body: Text('组卷页')),
        ),

        GoRoute(
          path: '/practice/:sessionId/result',
          builder: (context, state) => const Scaffold(
            body: ResultBody(
              summary: FinishSummary(
                total: 10,
                answered: 10,
                correct: 8,
                wrong: 2,
                omitted: 0,
                accuracy: 0.8,
                durationMs: 60000,
              ),
              sessionId: 's1',
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        enableScaleWH: () => false,
        enableScaleText: () => false,
        builder: (context, _) =>
            ChangeNotifierProvider<PracticeDraftStore>.value(
              value: PracticeDraftStore(),
              child: MaterialApp.router(
                theme: AppTheme.light(),
                routerConfig: router,
              ),
            ),
      ),
    );
    await tester.pump();

    // 从首页压上结果页（与"练习交卷"同形：结果页下面压着进练习前那一页）。
    unawaited(router.push('/practice/s1/result'));
    await tester.pumpAndSettle();
    expect(find.text('练这些错题'), findsOneWidget);

    await tester.tap(find.text('练这些错题'));
    await tester.pumpAndSettle();

    // 结果页已被组卷页替换：再返回应回到首页，而不是结果页。
    expect(find.text('组卷页'), findsOneWidget);
    expect(find.text('练这些错题'), findsNothing);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('首页'), findsOneWidget);
    expect(find.text('练这些错题'), findsNothing);
  });
}
