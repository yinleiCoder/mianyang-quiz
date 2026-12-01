// 填空题里的 Enter 归属：
//   · 输入框聚焦时，Enter 必须还给 IME/文本输入（由输入框自己的 Shortcuts 守卫），
//     不能被页面级的「Enter 作答」抢走；
//   · 输入法确认（done）后，onSubmitted 派发 SubmitAnswerIntent；
//   · 考试/题库预览没有注册这个 Intent 时，同一条路径不抛异常。

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

void main() {
  testWidgets('输入框聚焦时 Enter 不触发提交（还给 IME）', (tester) async {
    var submits = 0;
    await _pump(tester, onSubmit: () => submits++);

    await tester.enterText(find.byType(TextField), '北京');
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(submits, 0, reason: '页面级「Enter 作答」必须被输入框的守卫拦住');
  });

  testWidgets('IME done 才走 onSubmitted 触发提交', (tester) async {
    var submits = 0;
    await _pump(tester, onSubmit: () => submits++);

    await tester.enterText(find.byType(TextField), '北京');
    await tester.pump();

    // 框架文档指定的 onSubmitted 测法：sendKeyEvent 不会触发它。
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(submits, 1);
  });

  testWidgets('没有注册 SubmitAnswerIntent 时不抛异常（考试/题库预览）', (tester) async {
    await _pump(tester);

    await tester.enterText(find.byType(TextField), '北京');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(WidgetTester tester, {VoidCallback? onSubmit}) async {
  const content = QuestionContent(
    stem: [Block.text(text: '中国的首都是____。')],
    answer: BlankServerAnswer(values: ['北京']),
  );
  final input = FillBlankInputView(
    content: content,
    answer: null,
    onAnswerChanged: (_) {},
  );

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: onSubmit == null
              ? input
              : Actions(
                  actions: <Type, Action<Intent>>{
                    SubmitAnswerIntent: CallbackAction<SubmitAnswerIntent>(
                      onInvoke: (_) {
                        onSubmit();
                        return null;
                      },
                    ),
                  },
                  child: input,
                ),
        ),
      ),
    ),
  );
  await tester.pump();
}
