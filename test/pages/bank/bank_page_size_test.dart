// 题库分页数：设置里改完之后，题库页回到第一页并按新页大小重取。
//
// 为什么值得测：BankPage 在 IndexedStack 里不会因为去了一趟设置页就销毁，
// 只靠 initState 读一次偏好会让"改完回来还是旧页大小"。这条用真实的分页条
// 翻到第 3 页再改设置，钉住"回到第一页"这一步。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/pages.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 记录每次取数的页码与页大小。total 给 100 是为了让分页条出现。
class _RecordingQuestionRepository extends QuestionRepository {
  _RecordingQuestionRepository(super.client);

  final requests = <({int page, int pageSize})>[];

  @override
  Future<QuestionPage> listQuestions({
    QuestionFilter filter = const QuestionFilter(),
    int page = 1,
    int pageSize = 10,
    List<SubjectNode>? nodes,
  }) async {
    requests.add((page: page, pageSize: pageSize));
    return (rows: <QuestionBrief>[], total: 100);
  }
}

/// 参考数据不影响列表本体，给空集即可。
class _EmptySubjectRepository extends SubjectRepository {
  _EmptySubjectRepository(super.client);

  @override
  Future<List<SubjectNode>> fetchNodes({bool force = false}) async => const [];

  @override
  Future<List<QuestionTag>> fetchTags({bool force = false}) async => const [];
}

void main() {
  testWidgets('改每页题数后题库回到第一页并按新数量取数', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // setPageSize 会写本地偏好；不装 mock 存储时平台通道在测试里没有实现
    SharedPreferences.setMockInitialValues({});

    final client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_x',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    final questions = _RecordingQuestionRepository(client);
    final prefs = BankPrefsStore();

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, _) => MultiProvider(
          providers: [
            Provider<QuestionRepository>.value(value: questions),
            Provider<ListRepository>(create: (_) => ListRepository(client)),
            Provider<SubjectRepository>(
              create: (_) => _EmptySubjectRepository(client),
            ),
            ChangeNotifierProvider<BankPrefsStore>.value(value: prefs),
            ChangeNotifierProvider(
              create: (_) => FavoriteStore(FavoriteRepository(client)),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: BankPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(questions.requests, [(page: 1, pageSize: 10)]);

    // 翻到第 3 页（390 宽下翻页按钮是图标，tooltip 为「下一页」）
    await tester.tap(find.byTooltip('下一页'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('下一页'));
    await tester.pumpAndSettle();
    expect(questions.requests.last, (page: 3, pageSize: 10));

    // 设置页改了每页题数：题库要回到第一页，并按 20 道取数
    await prefs.setPageSize(20);
    await tester.pumpAndSettle();
    expect(questions.requests.last, (page: 1, pageSize: 20));
  });
}
