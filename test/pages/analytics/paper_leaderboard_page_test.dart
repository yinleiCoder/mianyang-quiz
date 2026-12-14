// 成绩榜页的三态与切档行为。
//
// 为什么值得测：
//   · 「榜上没有我」有三种原因（没交过 / 这场是自主练习 / 还在等判主观题），
//     文案必须原样来自服务端 viewer_note —— 讲错了学生会以为成绩丢了；
//   · 切档（全班/全校/全市/全省）必须**真的重新取数**并带上新 scope，
//     悄悄留在旧数据上会让人以为"全市和全班一样"；
//   · 0173 起教师必须先选本校班级（classId 随请求带上），无班级时退到全校，不能撞 22023；
//   · 桌面 1280×800 下不出现布局异常（repo 约定：每页都在这个窗口里过一遍）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/pages/pages.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('有成绩：显示名次、姓名与得分，我那一行在榜上', (tester) async {
    final fake = _FakeAnalytics(
      _board(
        viewer: const LeaderboardViewer(
          userId: 'u1',
          name: '唐涛',
          rank: 2,
          scopeTotal: 3,
          score: 80,
          fullScore: 100,
          percent: 0.8,
        ),
      ),
    );
    await _pump(tester, fake);

    expect(find.text('第 2 名'), findsOneWidget);
    expect(find.text('1班 · 共 3 人'), findsOneWidget);
    expect(find.text('唐涛（我）'), findsOneWidget);
    expect(find.text('张明'), findsOneWidget);
  });

  testWidgets('待阅卷：说出原因而不是显示空榜', (tester) async {
    final fake = _FakeAnalytics(_board(viewerNote: 'not_graded'));
    await _pump(tester, fake);

    expect(find.text('你已交卷，等主观题判完出分后才会进榜。'), findsOneWidget);
  });

  testWidgets('自主练习：说明为什么重做没上榜', (tester) async {
    final fake = _FakeAnalytics(_board(viewerNote: 'not_official'));
    await _pump(tester, fake);

    expect(find.textContaining('取最新一次官方成绩计入排行'), findsOneWidget);
  });

  testWidgets('切到全校：带着新 scope 重新取数', (tester) async {
    final fake = _FakeAnalytics(_board());
    await _pump(tester, fake);
    expect(fake.scopes, [LeaderboardScopeKey.classScope]);

    await tester.tap(find.text('全校'));
    await tester.pumpAndSettle();

    expect(fake.scopes, [
      LeaderboardScopeKey.classScope,
      LeaderboardScopeKey.school,
    ]);
  });

  testWidgets('切到全省：带着新 scope 重新取数', (tester) async {
    final fake = _FakeAnalytics(_board());
    await _pump(tester, fake);
    expect(fake.scopes, [LeaderboardScopeKey.classScope]);

    await tester.tap(find.text('全省'));
    await tester.pumpAndSettle();

    expect(fake.scopes, [
      LeaderboardScopeKey.classScope,
      LeaderboardScopeKey.province,
    ]);
  });

  testWidgets('教师进入：加载本校班级，默认选有作答的班并携带 classId', (tester) async {
    final fake = _FakeAnalytics(_board())..attemptCounts = {'c2': 5};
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
    expect(fake.classIds, ['c2'], reason: '默认进本卷有作答的班（跨专业也可选）');
    expect(find.text('盐亭职校'), findsOneWidget);
    expect(find.text('2班'), findsOneWidget);
  });

  testWidgets('教师切班：带着新 classId 重新取数', (tester) async {
    final fake = _FakeAnalytics(_board())..attemptCounts = {'c2': 5};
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

    await tester.tap(find.text('2班'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1班').last);
    await tester.pumpAndSettle();

    expect(fake.classIds, ['c2', 'c1']);
    expect(fake.scopes, [
      LeaderboardScopeKey.classScope,
      LeaderboardScopeKey.classScope,
    ]);
  });

  testWidgets('教师无班级：退到全校，不带着空 classId 请求全班', (tester) async {
    final fake = _FakeAnalytics(_board());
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

  testWidgets('我的位置：四档名次一起显示（全校 · 全市 · 全省）', (tester) async {
    final fake = _FakeAnalytics(
      _board(
        viewer: const LeaderboardViewer(
          userId: 'u1',
          name: '唐涛',
          rank: 2,
          scopeTotal: 3,
          score: 80,
          fullScore: 100,
          percent: 0.8,
          schoolRank: 3,
          schoolTotal: 10,
          cityRank: 3,
          cityTotal: 10,
          provinceRank: 3,
          provinceTotal: 10,
        ),
      ),
    );
    await _pump(tester, fake);

    expect(find.textContaining('全校 3/10'), findsOneWidget);
    expect(find.textContaining('全市 3/10'), findsOneWidget);
    expect(find.textContaining('全省 3/10'), findsOneWidget);
  });

  testWidgets('没绑学校：全市空榜时说出原因（no_school）', (tester) async {
    final fake = _FakeAnalytics(_board(viewerNote: 'no_school'));
    await _pump(tester, fake);

    expect(find.textContaining('先看全省'), findsOneWidget);
  });

  testWidgets('桌面 1280×800 下不出现布局异常', (tester) async {
    final fake = _FakeAnalytics(
      _board(
        viewer: const LeaderboardViewer(
          userId: 'u1',
          name: '唐涛',
          rank: 1,
          scopeTotal: 2,
          score: 98,
          fullScore: 100,
          percent: 0.98,
        ),
      ),
    );
    await _pump(tester, fake, size: const Size(1280, 800));

    expect(tester.takeException(), isNull);
  });
}

LeaderboardRow _row(
  String id,
  String name,
  int rank,
  double score, {
  bool isMe = false,
}) => LeaderboardRow(
  order: rank,
  rank: rank,
  userId: id,
  name: name,
  score: score,
  fullScore: 100,
  percent: score / 100,
  className: '1班',
  schoolName: '盐亭县职业技术学校',
  isMe: isMe,
);

PaperLeaderboard _board({LeaderboardViewer? viewer, String? viewerNote}) =>
    PaperLeaderboard(
      paper: const LeaderboardPaper(
        id: 'p1',
        title: '期中卷',
        fullScore: 100,
        examName: '月考',
      ),
      scope: const LeaderboardScope(key: 'class', label: '1班'),
      rows: [_row('u2', '张明', 1, 98), _row('u1', '唐涛', 2, 80, isMe: true)],
      viewer: viewer,
      viewerNote: viewerNote,
      stats: const LeaderboardStats(
        total: 2,
        avgScore: 89,
        avgPercent: 0.89,
        maxScore: 98,
        minScore: 80,
      ),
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

class _FakeAnalytics extends AnalyticsRepository {
  _FakeAnalytics(this.board) : super(_fakeClient);

  final PaperLeaderboard board;
  final List<LeaderboardScopeKey> scopes = [];
  final List<String?> classIds = [];
  Map<String, int> attemptCounts = const {};

  @override
  Future<PaperLeaderboard> fetchLeaderboard({
    required String paperId,
    LeaderboardScopeKey scope = LeaderboardScopeKey.classScope,
    String? classId,
  }) async {
    scopes.add(scope);
    classIds.add(classId);
    return board;
  }

  @override
  Future<Map<String, int>> fetchClassAttemptCounts({
    required String paperId,
  }) async => attemptCounts;
}

Future<void> _pump(
  WidgetTester tester,
  _FakeAnalytics fake, {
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
          home: const PaperLeaderboardPage(paperId: 'p1', paperTitle: '期中卷'),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pumpAndSettle();
}
