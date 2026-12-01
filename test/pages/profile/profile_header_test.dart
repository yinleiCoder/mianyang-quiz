// 「我的」页沉浸式头部：SliverAppBar、黑渐变、无背景时的熊猫封面（2026-12-01）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_sliver_header.dart';

void main() {
  testWidgets('资料在 SliverAppBar 内，全宽、有黑色渐变与熊猫默认封面', (tester) async {
    await _pump(tester);

    expect(find.byType(SliverAppBar), findsOneWidget);
    // 2026-12-01 用户口径：AppBar 里不写「我的」。
    expect(find.text('我的'), findsNothing);
    expect(find.text('张三'), findsOneWidget);
    expect(find.text('绵阳职校'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile-cover-gradient')),
      findsOneWidget,
    );
    // 没有 background_url 时用默认封面（主题渐变 + 熊猫）。
    expect(find.byType(AppPanda), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  const profile = Profile(
    userId: 'u1',
    name: '张三',
    phone: '13800138000',
    identity: 'student',
  );

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              ProfileSliverHeader(
                profile: profile,
                schoolName: '绵阳职校',
                localBackgroundPath: null,
                uploading: false,
                onPickBackground: () {},
                onSettings: () {},
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}
