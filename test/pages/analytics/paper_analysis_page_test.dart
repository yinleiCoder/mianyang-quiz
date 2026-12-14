// 试题分析页的行为。
//
// 为什么值得测：
//   · **0 次判分 ≠ 0% 正确率**（服务端给 null，页面必须显示「—」）——这是全站反复强调的
//     一条口径，最容易被后来的人"顺手补个 0"；
//   · 「谁选了什么」展开后才出现，且答案项要被标出来；
//   · 切档（全班/全校/全市）必须真的重新取数；
//   · 服务端 42501（没出分）要变成"看不了"的错误态，而不是白屏；
//   · 0173 起教师只能看本校：分析页只给「全班 / 全校」，班级来自本校班级级联选择。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/pages/pages.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('有作答：显示题号、题型、正确率与作答人数', (tester) async {
    await _pump(tester, _Fake(_stats()));

    expect(find.text('第 1 题'), findsOneWidget);
    expect(find.textContaining('单选题'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.textContaining('作答 2/2'), findsOneWidget);
    expect(find.textContaining('本次考试 2 人参与'), findsOneWidget);
  });

  testWidgets('还没判分：正确率显示「—」，不是 0%', (tester) async {
    await _pump(
      tester,
      _Fake(
        _stats(
          items: [_item(seq: 1, correctRate: null, graded: 0, correct: 0)],
        ),
      ),
    );

    expect(find.text('—'), findsOneWidget);
    expect(find.text('0%'), findsNothing, reason: '0 次判分不等于全错');
  });

  testWidgets('展开后给出选项分布与错答名单', (tester) async {
    await _pump(tester, _Fake(_stats()));

    // 折叠时不该有选项文本
    expect(find.text('Ctrl键'), findsNothing);

    await tester.tap(find.text('第 1 题'));
    await tester.pumpAndSettle();

    expect(find.text('Ctrl键'), findsOneWidget);
    expect(find.text('Shift键'), findsOneWidget);
    expect(find.textContaining('张明'), findsWidgets, reason: '谁选了什么要看得见');
    expect(find.textContaining('答错的 1 人'), findsOneWidget);
  });

  testWidgets('切到全校：带着新 scope 重新取数', (tester) async {
    final fake = _Fake(_stats());
    await _pump(tester, fake);
    expect(fake.scopes, [LeaderboardScopeKey.classScope]);

    await tester.tap(find.text('全校'));
    await tester.pumpAndSettle();

    expect(fake.scopes, [
      LeaderboardScopeKey.classScope,
      LeaderboardScopeKey.school,
    ]);
  });

  testWidgets('教师看分析：只有全班/全校两档，并带本校 classId', (tester) async {
    final fake = _Fake(_stats())..attemptCounts = {'c1': 3};
    await _pump(
      tester,
      fake,
      profile: const Profile(
        userId: 't1',
        name: '王老师',
        identity: 'teacher',
        schoolId: 's1',
      ),
      users: _FakeUsers(
        schools: const [School(id: 's1', name: '盐亭职校')],
        classes: const [
          SchoolClass(id: 'c1', schoolId: 's1', majorNodeId: 'm1', name: '1班'),
          SchoolClass(id: 'c2', schoolId: 's1', majorNodeId: 'm2', name: '2班'),
        ],
      ),
    );

    expect(fake.scopes, [LeaderboardScopeKey.classScope]);
    expect(fake.classIds, ['c1']);
    expect(find.text('全市'), findsNothing);
    expect(find.text('全省'), findsNothing);
    expect(find.text('1班'), findsOneWidget);
  });

  testWidgets('教师无班级：退到全校，不请求空 classId 的全班', (tester) async {
    final fake = _Fake(_stats());
    await _pump(
      tester,
      fake,
      profile: const Profile(
        userId: 't1',
        name: '王老师',
        identity: 'teacher',
        schoolId: 's1',
      ),
      users: _FakeUsers(schools: const [], classes: const []),
    );

    expect(fake.scopes, [LeaderboardScopeKey.school]);
    expect(fake.classIds, [null]);
  });

  testWidgets('没出分（服务端 42501）：显示错误态与重试，不是白屏', (tester) async {
    await _pump(tester, _Fake(_stats(), fail: true));

    expect(find.text('看不了这份分析'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });

  testWidgets('桌面 1280×800 下不出现布局异常', (tester) async {
    await _pump(tester, _Fake(_stats()), size: const Size(1280, 800));

    expect(tester.takeException(), isNull);
  });
}

PaperQuestionStats _stats({List<QuestionStat>? items}) => PaperQuestionStats(
  items: items ?? [_item()],
  studentLimit: 50,
  totals: const QuestionStatsTotals(attempts: 2),
);

QuestionStat _item({
  int seq = 1,
  double? correctRate = 0.5,
  int graded = 2,
  int correct = 1,
}) => QuestionStat(
  itemId: 'i1',
  seq: seq,
  qtype: 'single_choice',
  score: 3,
  total: 2,
  blank: 0,
  graded: graded,
  correct: correct,
  correctRate: correctRate,
  options: [
    const QuestionOptionStat(
      key: 'A',
      text: 'Shift键',
      isAnswer: true,
      count: 1,
      students: [OptionStudent(userId: 'u1', name: '张明', className: '1班')],
    ),
    const QuestionOptionStat(
      key: 'C',
      text: 'Ctrl键',
      count: 1,
      students: [OptionStudent(userId: 'u2', name: '唐涛', className: '1班')],
    ),
  ],
  wrongStudents: const [
    WrongStudent(userId: 'u2', name: '唐涛', className: '1班', label: 'C'),
  ],
  wrongTotal: 1,
);

final SupabaseClient _fakeClient = SupabaseClient(
  'https://example.supabase.co',
  'sb_publishable_x',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

const _studentProfile = Profile(userId: 'u1', name: '唐涛', identity: 'student');

class _FakeAuthStore extends AuthStore {
  _FakeAuthStore(this._profile, AuthService auth, UserRepository users)
    : super(auth, users);

  final Profile _profile;

  @override
  Profile? get profile => _profile;
}

class _FakeUsers extends UserRepository {
  _FakeUsers({required this.schools, required this.classes})
    : super(_fakeClient);

  final List<School> schools;
  final List<SchoolClass> classes;

  @override
  Future<List<School>> fetchSchools({bool onlyActive = true}) async => schools;

  @override
  Future<List<SchoolClass>> fetchClasses({String? schoolId}) async =>
      schoolId == null
      ? classes
      : classes.where((c) => c.schoolId == schoolId).toList();
}

class _Fake extends AnalyticsRepository {
  _Fake(this.stats, {this.fail = false}) : super(_fakeClient);

  final PaperQuestionStats stats;
  final bool fail;
  final List<LeaderboardScopeKey> scopes = [];
  final List<String?> classIds = [];
  Map<String, int> attemptCounts = const {};

  @override
  Future<PaperQuestionStats> fetchQuestionStats({
    required String paperId,
    LeaderboardScopeKey scope = LeaderboardScopeKey.classScope,
    String? classId,
  }) async {
    scopes.add(scope);
    classIds.add(classId);
    if (fail) throw const NetworkException();
    return stats;
  }

  @override
  Future<Map<String, int>> fetchClassAttemptCounts({
    required String paperId,
  }) async => attemptCounts;
}

Future<void> _pump(
  WidgetTester tester,
  _Fake fake, {
  Size size = const Size(390, 844),
  Profile profile = _studentProfile,
  _FakeUsers? users,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fakeUsers = users ?? _FakeUsers(schools: const [], classes: const []);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, _) => MultiProvider(
        providers: [
          Provider<AnalyticsRepository>.value(value: fake),
          Provider<UserRepository>.value(value: fakeUsers),
          ChangeNotifierProvider<AuthStore>(
            create: (_) =>
                _FakeAuthStore(profile, AuthService(_fakeClient), fakeUsers),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const PaperAnalysisPage(paperId: 'p1', paperTitle: '期中卷'),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pumpAndSettle();
}
