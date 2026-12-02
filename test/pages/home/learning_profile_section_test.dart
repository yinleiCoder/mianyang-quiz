// 首页「我的学习画像」的加载态（2026-12-02）。
//
// 用户反馈：首页这一块一直停在等待动画。这里钉住最关键的一条：
// 与首页预取共用同一个请求（同一个 Future）时，返回后必须离开加载态。
// 首页预取（HomePage._maybePrefetchLearningProfile）与区块的 _load 会先后
// 调到同一个仓储方法；仓储层对同 key 的请求做了 in-flight 合并。

import 'dart:async';

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/home/widgets/learning_profile_section.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('预取与区块共用同一个请求：请求返回后离开加载态', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeLearningRepository();

    // 模拟首页预取：先发起同一个请求，再让区块挂载（区块会复用它）。
    final prefetch = repo.fetchLearningProfile();

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        enableScaleWH: () => false,
        enableScaleText: () => false,
        builder: (context, _) => Provider<LearningRepository>.value(
          value: repo,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: SingleChildScrollView(child: LearningProfileSection()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(AppLottie), findsOneWidget, reason: '请求在途时是等待动画');
    // 预取与区块各调一次仓储，但仓储对同 key 在途请求做了合并（这里用同一个 Future 模拟）。
    expect(repo.calls, 2);

    repo.complete(_profile());
    await prefetch;
    await tester.pumpAndSettle();

    expect(find.byType(AppLottie), findsNothing, reason: '请求已返回，不该还停在等待动画');
    // 区块标题 + 画像卡自带的标题。
    expect(find.text('我的学习画像'), findsNWidgets(2));
  });

  testWidgets('请求失败显示重试，而不是一直转圈', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeLearningRepository();

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        enableScaleWH: () => false,
        enableScaleText: () => false,
        builder: (context, _) => Provider<LearningRepository>.value(
          value: repo,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: SingleChildScrollView(child: LearningProfileSection()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    repo.fail(const NetworkException());
    await tester.pumpAndSettle();

    expect(find.text('重试'), findsOneWidget);
    expect(find.byType(AppLottie), findsNothing);
  });
}

LearningProfile _profile() => const LearningProfile(
  student: LearningProfileStudent(name: '张三'),
  windowDays: 90,
  axes: [],
  caveats: [],
);

class _FakeLearningRepository extends LearningRepository {
  _FakeLearningRepository() : super(_client);

  static final SupabaseClient _client = SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_x',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  final Completer<LearningProfile> _completer = Completer<LearningProfile>();
  late final Future<LearningProfile> _shared = _completer.future;
  int calls = 0;

  @override
  Future<LearningProfile> fetchLearningProfile({
    int days = 90,
    String? studentId,
  }) {
    calls++;
    // 模拟仓储的 in-flight 合并：所有调用方等同一个 Future。
    return _shared;
  }

  void complete(LearningProfile profile) => _completer.complete(profile);
  void fail(Object error) => _completer.completeError(error);
}
