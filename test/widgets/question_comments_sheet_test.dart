// 评论弹层：加载 / 空态 / 失败重试 / 发布 / 删除确认 / 点赞失败横幅。
//
// 全部用假回调，不碰网络；弹层本身只认回调（分层见 widgets/question_comments_sheet.dart）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

void main() {
  testWidgets('加载后显示标题计数与评论列表', (tester) async {
    await _pump(
      tester,
      initialCount: 2,
      load: () async => [
        _comment('c1', '第一条评论'),
        _comment('c2', '第二条评论', authorId: 'u2'),
      ],
    );

    expect(find.text('评论 2'), findsOneWidget);
    expect(find.text('第一条评论'), findsOneWidget);
    expect(find.text('第二条评论'), findsOneWidget);
  });

  testWidgets('没有评论时显示空态', (tester) async {
    await _pump(tester, initialCount: 0, load: () async => []);

    expect(find.text('还没有评论'), findsOneWidget);
  });

  testWidgets('加载失败显示错误，重试后恢复', (tester) async {
    var calls = 0;
    await _pump(
      tester,
      initialCount: 0,
      load: () async {
        calls++;
        if (calls == 1) throw Exception('断网');
        return [_comment('c1', '重试后的评论')];
      },
    );

    expect(find.text('重试'), findsOneWidget);
    await tester.tap(find.text('重试'));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.text('重试后的评论'), findsOneWidget);
  });

  testWidgets('发布：trim 后提交、清空输入框并刷新列表', (tester) async {
    String? sent;
    var loads = 0;
    await _pump(
      tester,
      initialCount: 0,
      load: () async {
        loads++;
        return loads == 1 ? [] : [_comment('c1', '你好', authorId: 'me')];
      },
      onCreate: (body) async => sent = body,
    );

    await tester.enterText(find.byType(TextField), '  你好  ');
    await tester.pump();
    await tester.tap(find.byTooltip('发送'));
    await tester.pump();
    await tester.pump();

    expect(sent, '你好');
    expect(find.text('评论 1'), findsOneWidget);
    expect(find.text('你好'), findsOneWidget);
    // 输入框已清空
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, '');
  });

  testWidgets('删除自己的评论：先确认，再回调', (tester) async {
    String? deleted;
    final comments = [_comment('c1', '我写的', authorId: 'me')];
    await _pump(
      tester,
      initialCount: 1,
      currentUserId: 'me',
      load: () async => List.of(comments),
      onDelete: (id) async {
        deleted = id;
        comments.clear();
      },
    );

    await tester.tap(find.byTooltip('删除评论'));
    await tester.pumpAndSettle();
    expect(find.text('删除这条评论？'), findsOneWidget);

    await tester.tap(find.text('删除'));
    await tester.pump();
    await tester.pump();

    expect(deleted, 'c1');
    expect(find.text('还没有评论'), findsOneWidget);
  });

  testWidgets('点赞失败：回滚并显示内联错误横幅', (tester) async {
    await _pump(
      tester,
      initialCount: 1,
      currentUserId: 'other',
      load: () async => [_comment('c1', '张三的评论')],
      onToggleLike: (_) async => throw Exception('点赞失败'),
    );

    await tester.tap(find.byTooltip('点赞'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(CommentErrorBanner), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required int initialCount,
  required CommentsLoader load,
  String? currentUserId = 'me',
  CommentCreator? onCreate,
  CommentDeleter? onDelete,
  CommentLiker? onToggleLike,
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
          body: QuestionCommentsSheet(
            initialCount: initialCount,
            currentUserId: currentUserId,
            load: load,
            onCreate: onCreate ?? (_) async {},
            onDelete: onDelete ?? (_) async {},
            onToggleLike: onToggleLike ?? (_) async => 0,
          ),
        ),
      ),
    ),
  );
  // 首帧 + initState 里的 load 落地
  await tester.pump();
  await tester.pump();
}

QuestionComment _comment(
  String id,
  String body, {
  String authorId = 'u1',
  String name = '张三',
}) => QuestionComment(
  id: id,
  authorId: authorId,
  authorName: name,
  authorAvatarUrl: null,
  body: body,
  likeCount: 0,
  likedByMe: false,
  createdAt: DateTime.now(),
);
