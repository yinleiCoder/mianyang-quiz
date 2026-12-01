// AsyncSliverView：加载/失败占满视口，有数据交给调用方的 sliver。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

void main() {
  testWidgets('加载中：SliverFillRemaining + 等待动画', (tester) async {
    await _pump(
      tester,
      const AsyncSliverView<int>(
        state: AsyncLoading(),
        sliverBuilder: _dataSliver,
      ),
    );
    await tester.pump();

    expect(find.byType(SliverFillRemaining), findsOneWidget);
    expect(find.byKey(const ValueKey('loading-lottie')), findsOneWidget);
  });

  testWidgets('失败：显示服务端文案与重试', (tester) async {
    await _pump(
      tester,
      const AsyncSliverView<int>(
        state: AsyncFailure(ServerException('失败了')),
        sliverBuilder: _dataSliver,
      ),
    );
    await tester.pump();

    expect(find.text('失败了'), findsOneWidget);
    expect(find.text('重试'), findsNothing); // 没传 onRetry
  });

  testWidgets('有数据：渲染调用方给的 sliver', (tester) async {
    await _pump(
      tester,
      const AsyncSliverView<int>(
        state: AsyncData(7),
        sliverBuilder: _dataSliver,
      ),
    );
    await tester.pump();

    expect(find.text('数据 7'), findsOneWidget);
    expect(find.byType(SliverFillRemaining), findsNothing);
  });
}

Widget _dataSliver(int value) =>
    SliverToBoxAdapter(child: Text('数据 $value'));

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        home: Scaffold(
          body: CustomScrollView(slivers: [child]),
        ),
      ),
    ),
  );
  await tester.pump();
}
