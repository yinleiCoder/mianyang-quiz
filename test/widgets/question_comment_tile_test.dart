// 评论单条：删除入口只给自己的评论；点赞能乐观翻转、失败回滚。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

void main() {
  testWidgets('自己的评论有删除入口，别人的没有', (tester) async {
    await _pump(tester, comment: _comment(authorId: 'me'), isMine: true);
    expect(find.byTooltip('删除评论'), findsOneWidget);

    await _pump(tester, comment: _comment(authorId: 'other'), isMine: false);
    expect(find.byTooltip('删除评论'), findsNothing);
  });

  testWidgets('点赞：先本地翻转，再用服务端计数校准', (tester) async {
    var toggled = 0;
    await _pump(
      tester,
      comment: _comment(liked: false, likeCount: 2),
      isMine: false,
      onToggleLike: () async {
        toggled++;
        return 3;
      },
    );

    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byTooltip('点赞'));
    await tester.pump();

    expect(toggled, 1);
    expect(find.text('3'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget, reason: '已点赞');
  });

  testWidgets('点赞失败：回滚计数并把错误交给外层', (tester) async {
    String? error;
    await _pump(
      tester,
      comment: _comment(liked: false, likeCount: 2),
      isMine: false,
      onToggleLike: () async => throw Exception('点赞失败'),
      onLikeError: (message) => error = message,
    );

    await tester.tap(find.byTooltip('点赞'));
    await tester.pump();

    expect(find.text('2'), findsOneWidget, reason: '失败后回到原计数');
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(error, isNotNull);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required QuestionComment comment,
  required bool isMine,
  Future<int> Function()? onToggleLike,
  ValueChanged<String>? onLikeError,
}) async {
  tester.view.physicalSize = const Size(390, 844);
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
          body: QuestionCommentTile(
            comment: comment,
            isMine: isMine,
            onToggleLike: onToggleLike ?? () async => comment.likeCount,
            onDelete: isMine ? () {} : null,
            onLikeError: onLikeError,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

QuestionComment _comment({
  String authorId = 'u1',
  bool liked = false,
  int likeCount = 0,
}) => QuestionComment(
  id: 'c1',
  authorId: authorId,
  authorName: '张三',
  authorAvatarUrl: null,
  body: '这道题的解析很清楚',
  likeCount: likeCount,
  likedByMe: liked,
  createdAt: DateTime.now(),
);
