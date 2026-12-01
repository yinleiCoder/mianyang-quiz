// 学习画像详情页：我的 → 班级 → 选同学 → 叠加对比。
//
// 用 fake LearningRepository 直接给构造好的实体，不起网络。
// 没有班级的账号必须看到「班级」置灰 + 原因，而不是一个点了没反应的按钮。
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/pages.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthStore extends AuthStore {
  _FakeAuthStore(this._fakeProfile, AuthService auth, UserRepository users)
    : super(auth, users);

  final Profile _fakeProfile;

  @override
  Profile? get profile => _fakeProfile;
}

class _FakeLearning extends LearningRepository {
  _FakeLearning({
    required this.mine,
    required this.other,
    required this.classmates,
  }) : super(
         SupabaseClient(
           'https://example.supabase.co',
           'sb_publishable_x',
           authOptions: const AuthClientOptions(autoRefreshToken: false),
         ),
       );

  final LearningProfile mine;
  final LearningProfile other;
  final List<Classmate> classmates;

  @override
  Future<LearningProfile> fetchLearningProfile({
    int days = 90,
    String? studentId,
  }) async => studentId == null ? mine : other;

  @override
  Future<List<Classmate>> fetchClassmates(String classId) async => classmates;
}

LearningProfileAxis _axis(String key, String label, double score) {
  return LearningProfileAxis(
    key: key,
    label: label,
    score: score,
    raw: const {},
    sample: 30,
    sufficient: true,
    hint: 'hint',
  );
}

LearningProfile _learningProfile(String name, {double base = 60}) {
  return LearningProfile(
    student: LearningProfileStudent(name: name),
    windowDays: 90,
    axes: [
      _axis('mastery', '掌握力', base + 5),
      _axis('accuracy', '准确率', base),
      _axis('effort', '勤奋度', base - 5),
      _axis('growth', '进步力', base + 2),
      _axis('breadth', '知识面', base + 10),
      _axis('stability', '稳定性', base - 8),
    ],
    caveats: const ['画像只反映最近 90 天的练习数据，不代表能力全貌'],
  );
}

Profile _profile({String? classId = 'c1'}) {
  return Profile(userId: 'me', name: '我', identity: 'student', classId: classId);
}

_FakeLearning _fake() {
  return _FakeLearning(
    mine: _learningProfile('我'),
    other: _learningProfile('王五', base: 70),
    classmates: const [Classmate(userId: 'u2', name: '王五')],
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required Profile profile,
  required LearningRepository learning,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final client = SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_x',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      enableScaleWH: () => false,
      enableScaleText: () => false,
      builder: (context, child) => MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthStore>(
            create: (_) => _FakeAuthStore(
              profile,
              AuthService(client),
              UserRepository(client),
            ),
          ),
          Provider<LearningRepository>.value(value: learning),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LearningProfilePage(),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('我的 → 班级 → 选同学：出现叠加对比卡', (tester) async {
    await _pump(tester, profile: _profile(), learning: _fake());

    expect(find.text('我的学习画像'), findsOneWidget);
    expect(find.textContaining('本班同学可见'), findsOneWidget);
    expect(find.text('六项指标怎么算'), findsOneWidget);

    await tester.tap(find.text('班级'));
    await tester.pumpAndSettle();
    expect(find.text('对比同学'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('王五').last);
    await tester.pumpAndSettle();

    expect(find.text('我 vs 王五'), findsOneWidget);
    expect(find.text('差值'), findsOneWidget);
    // 切回「我的」应恢复单人卡片
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.text('我 vs 王五'), findsNothing);
    expect(find.text('我的学习画像'), findsOneWidget);
  });

  testWidgets('没有班级：班级置灰并说明原因', (tester) async {
    await _pump(
      tester,
      profile: _profile(classId: null),
      learning: _fake(),
    );

    expect(find.text('还没有班级，暂不能看同学画像'), findsOneWidget);

    await tester.tap(find.text('班级'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
  });
}
