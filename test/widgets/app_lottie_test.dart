// AppLottie：尺寸、灰度、测试暂停开关。
//
// 全局暂停由 test/flutter_test_config.dart 打开；这里验证它确实传到了内部的
// Lottie 组件（否则循环动画会让 pumpAndSettle 挂死）。

import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

void main() {
  testWidgets('按给定尺寸渲染，测试期内部 Lottie 不播放', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: AppLottie(
            asset: AppAnimations.waiting,
            width: 100,
            height: 50,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.getSize(find.byType(Lottie)), const Size(100, 50));
    expect(tester.widget<Lottie>(find.byType(Lottie)).animate, isFalse);
  });

  testWidgets('grayscale 用 ColorFiltered 包住，animate:false 生效', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: AppLottie(
            asset: AppAnimations.flame,
            width: 40,
            height: 50,
            animate: false,
            grayscale: true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(ColorFiltered), findsOneWidget);
    expect(tester.widget<Lottie>(find.byType(Lottie)).animate, isFalse);
  });
}
