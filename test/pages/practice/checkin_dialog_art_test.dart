// 签到弹窗插画：签到前熊猫、签到成功后换成功 Lottie（2026-12-01）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/pages/practice/widgets/checkin_dialog_art.dart';

void main() {
  testWidgets('签到前显示兴奋熊猫', (tester) async {
    await _pump(tester, done: false);
    expect(find.byKey(const ValueKey('checkin-excited-panda')), findsOneWidget);
    expect(find.byKey(const ValueKey('checkin-success-lottie')), findsNothing);
  });

  testWidgets('签到成功后显示成功 Lottie', (tester) async {
    await _pump(tester, done: true);
    expect(find.byKey(const ValueKey('checkin-success-lottie')), findsOneWidget);
    expect(find.byKey(const ValueKey('checkin-excited-panda')), findsNothing);
  });
}

Future<void> _pump(WidgetTester tester, {required bool done}) async {
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: Center(child: CheckinDialogArt(done: done))),
      ),
    ),
  );
  await tester.pump();
}
