// 学习画像详情页（「我的」→ 学习与成长 → 学习画像）。
//
// 三种形态：
//   · 我的：与首页同一个 LearningProfileView；
//   · 班级、未选同学：仍显示我的画像，提示"选一位同学对比"；
//   · 班级、已选同学：LearningProfileCompare（一张雷达两条线 + 逐轴差值）。
// 底部固定挂「六项指标怎么算」（默认折叠）。
//
// 数据：自己走 student_learning_profile（0128/0133），同学走 classmate_learning_profile（0154）。
// 名册来自 profiles（RLS select_any_auth）。只有学生有画像——教师进来给 EmptyState，
// 不拿一份空六轴冒充"你的画像"。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/analytics/state/learning_profile_controller.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/learning_profile_scope_bar.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:provider/provider.dart';

class LearningProfilePage extends StatefulWidget {
  const LearningProfilePage({super.key});

  @override
  State<LearningProfilePage> createState() => _LearningProfilePageState();
}

class _LearningProfilePageState extends State<LearningProfilePage> {
  LearningProfileController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final profile = context.read<AuthStore>().profile;
    if (profile == null) return;
    final controller = LearningProfileController(
      learning: context.read<LearningRepository>(),
      myUserId: profile.userId,
      classId: profile.classId,
    );
    _controller = controller;
    // 不在 didChangeDependencies 里直接 load：notifyListeners 会撞上正在进行的 build。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.loadMine();
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // select 注册依赖：profile 从 null 变成有值时 didChangeDependencies 会再跑一次。
    final profile = context.select<AuthStore, Profile?>((auth) => auth.profile);
    final controller = _controller;
    if (profile == null || controller == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('学习画像')),
        body: const LoadingState(message: '正在加载档案…'),
      );
    }
    if (profile.identityValue != Identity.student) {
      return Scaffold(
        appBar: AppBar(title: const Text('学习画像')),
        body: const EmptyState(
          icon: Icons.radar_rounded,
          title: '学习画像只对学生的学籍班级开放',
          message: '教师账号可以在网页端的班级页或学生页查看学生的画像。',
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('学习画像')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => ListView(
            padding: EdgeInsets.all(AppMetrics.pagePadding.r),
            children: [
              LearningProfileScopeBar(
                scope: controller.scope,
                hasClass: controller.hasClass,
                classmatesState: controller.classmatesState,
                selectedClassmateId: controller.selectedClassmateId,
                onScopeChanged: controller.selectScope,
                onClassmateChanged: controller.selectClassmate,
                onRetryClassmates: controller.loadClassmates,
              ),
              SizedBox(height: AppMetrics.gapMd.r),
              _profileArea(context, controller),
              SizedBox(height: AppMetrics.gapXl.r),
              const LearningProfileMethodology(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileArea(
    BuildContext context,
    LearningProfileController controller,
  ) {
    return switch (controller.mine) {
      AsyncLoading<LearningProfile>() => _loadingCard(),
      AsyncFailure<LearningProfile>(:final error) => ErrorState(
        message: error.message,
        onRetry: controller.loadMine,
      ),
      AsyncData<LearningProfile>(:final value) => _loaded(
        context,
        controller,
        value,
      ),
    };
  }

  Widget _loaded(
    BuildContext context,
    LearningProfileController controller,
    LearningProfile mine,
  ) {
    final comparing =
        controller.scope == ProfileScope.classScope &&
        controller.selectedClassmateId != null;
    if (!comparing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LearningProfileView(profile: mine),
          if (controller.scope == ProfileScope.classScope) ...[
            SizedBox(height: AppMetrics.gapMd.r),
            Text(
              '选一位同学，把两张画像叠在同一张雷达图上对比。',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      );
    }

    return switch (controller.other) {
      null || AsyncLoading<LearningProfile>() => _loadingCard(),
      AsyncFailure<LearningProfile>(:final error) => ErrorState(
        message: error.message,
        onRetry: controller.retryOther,
      ),
      AsyncData<LearningProfile>(:final value) => LearningProfileCompare(
        mine: mine,
        other: value,
      ),
    };
  }

  Widget _loadingCard() {
    return DuoCard(
      child: SizedBox(
        height: 160.r,
        child: Center(
          child: AppLottie(
            asset: AppAnimations.waiting,
            width: 120.r,
            height: 52.r,
          ),
        ),
      ),
    );
  }
}
