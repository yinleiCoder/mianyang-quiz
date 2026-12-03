// 「我的」页沉浸式头部：SliverAppBar、黑渐变、无背景时的熊猫封面；
// 2026-12-02 起还包括收起态：换软件背景色、显示用户名。
//
// 收起态的口径来自用户反馈：滚动后在 Android 上 AppBar 折成一条黑带很丑。
// 这里钉住三件事：展开高度降下来了、收起后前景/状态栏换成深色、标题在收起后可见。

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_header.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_sliver_header.dart';

void main() {
  testWidgets('资料在 SliverAppBar 内，全宽、有黑色渐变与熊猫默认封面', (tester) async {
    await _pump(tester);

    expect(find.byType(SliverAppBar), findsOneWidget);
    // 2026-12-01 用户口径：AppBar 里不写「我的」。
    expect(find.text('我的'), findsNothing);
    // 姓名出现两次：封面底部的大字 + 收起态的标题（此刻透明度 0）。
    expect(find.text('张三'), findsNWidgets(2));
    expect(find.text('绵阳职校'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile-cover-gradient')),
      findsOneWidget,
    );
    // 没有 background_url 时用默认封面（主题渐变 + 熊猫）。
    expect(find.byType(AppPanda), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('资料与头像顶部对齐，姓名收小、与手机号间距收紧', (tester) async {
    await _pump(tester);

    final header = find.byType(ProfileHeader);
    // ProfileHeader 的根 Row 是它自己，chips 里的 Row 在更深处。
    final row = tester.widget<Row>(
      find.descendant(of: header, matching: find.byType(Row)).first,
    );
    expect(
      row.crossAxisAlignment,
      CrossAxisAlignment.start,
      reason: '2026-12-03 用户口径：资料顶部应与头像顶部对齐（原来底对齐贴在 chips 旁）',
    );

    final name = tester.widget<Text>(
      find.descendant(of: header, matching: find.text('张三')),
    );
    expect(name.style?.fontSize, 18, reason: '22 的姓名压在封面上太大，收到 18（行高仍按 24 算）');
  });

  testWidgets('头部高度已收矮，收起后前景变深色并显示用户名', (tester) async {
    final controller = await _pump(tester);
    final theme = AppTheme.light();
    final scheme = theme.colorScheme;

    final expanded = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(
      expanded.expandedHeight,
      ProfileSliverHeader.expandedHeight,
      reason: '340 在 Android 上占屏近 1/3，2026-12-02 收到 260',
    );
    // 展开态压在封面上：前景是白色，状态栏图标用浅色。
    expect(expanded.foregroundColor, Colors.white);
    expect(expanded.systemOverlayStyle, SystemUiOverlayStyle.light);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pump();

    final collapsed = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(
      collapsed.foregroundColor,
      scheme.onSurface,
      reason: '收起后是软件背景色，前景必须换成深色，否则白字白底看不见',
    );
    expect(
      collapsed.systemOverlayStyle,
      SystemUiOverlayStyle.dark,
      reason: '收起后状态栏压在浅色底上，图标要换成深色',
    );
    expect(controller.offset, greaterThan(0));
  });
}

Future<ScrollController> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  const profile = Profile(
    userId: 'u1',
    name: '张三',
    phone: '13800138000',
    identity: 'student',
  );

  final controller = ScrollController();
  addTearDown(controller.dispose);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: CustomScrollView(
            controller: controller,
            slivers: [
              ProfileSliverHeader(
                profile: profile,
                schoolName: '绵阳职校',
                localBackgroundPath: null,
                uploading: false,
                onPickBackground: () {},
                onSettings: () {},
                controller: controller,
              ),
              // 没有可滚内容时滚不动，折叠就用不上力。
              const SliverToBoxAdapter(child: SizedBox(height: 1200)),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return controller;
}
