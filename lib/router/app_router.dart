// 路由表与登录守卫。
//
// 结构：登录后的四个主页面挂在 StatefulShellRoute.indexedStack 下（各自保留导航栈与
// 滚动位置，切 tab 不会重置页面）；练习、组卷、题目详情这类"全屏页"挂在壳之外，
// 不显示底部导航。
//
// **登录守卫是全局唯一的会话失效处理点。** 不要在每个页面里各写一遍
// "catch AuthException 就跳登录"：
//   · 令牌过期时 supabase 会在 authStateChanges 上发出 signedOut，
//     AuthStore 收到后刷新档案并 notifyListeners
//   · 本路由 refreshListenable 挂了同一个 store，于是重新求值 redirect，
//     把用户送回登录页
// 页面只需要展示错误文案，跳转由这里统一负责。

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/router/routes.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/pages.dart';
import 'package:mianyang_quiz/router/route_observer.dart';

/// 未登录也能访问的路径。
const _publicPaths = {
  AppRoutes.loginPath,
  AppRoutes.registerPath,
  AppRoutes.emailVerifyPath,
  // 忘记密码必须在这里：要走这条的人**恰恰是登不上的那批人**。
  // 反过来，忘了密码的用户一旦重置成功并自动登录，下面的守卫会把他送回首页 —— 正合预期。
  AppRoutes.forgotPasswordPath,
};

GoRouter createAppRouter(AuthStore auth) {
  return GoRouter(
    initialLocation: AppRoutes.homePath,
    refreshListenable: auth,
    // 给"从子页面返回时该重拉"的页面用（如错题本，见 route_observer.dart）
    observers: [appRouteObserver],
    redirect: (context, state) {
      // 会话还没恢复完就别急着判断——否则冷启动会闪一下登录页
      if (!auth.isReady) return null;

      final path = state.uri.path;
      final isPublic = _publicPaths.contains(path);

      if (!auth.isSignedIn) return isPublic ? null : AppRoutes.loginPath;
      // 已登录还去登录/注册页，直接送回首页
      if (isPublic && path != AppRoutes.emailVerifyPath) {
        return AppRoutes.homePath;
      }
      return null;
    },
    routes: [
      // ---------- 登录后的主壳（底部导航内）----------
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            BadgedAppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.homePath,
                name: AppRoutes.homeName,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.bankPath,
                name: AppRoutes.bankName,
                builder: (context, state) => const BankPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.aiPath,
                name: AppRoutes.aiName,
                builder: (context, state) => const AiPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.recordsPath,
                name: AppRoutes.recordsName,
                builder: (context, state) => RecordsPage(
                  // 结果页会带 ?tab=wrong 直接落到错题本页签
                  initialTab:
                      state.uri.queryParameters[AppRoutes.recordsTabQuery],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profilePath,
                name: AppRoutes.profileName,
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),

      // ---------- 公开页 ----------
      GoRoute(
        path: AppRoutes.loginPath,
        name: AppRoutes.loginName,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.registerPath,
        name: AppRoutes.registerName,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: AppRoutes.emailVerifyPath,
        name: AppRoutes.emailVerifyName,
        builder: (context, state) => const EmailVerifyPage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordPath,
        name: AppRoutes.forgotPasswordName,
        builder: (context, state) => const ForgotPasswordPage(),
      ),

      // ---------- 全屏页（壳之外，不显示底部导航）----------
      GoRoute(
        path: AppRoutes.questionDetailPath,
        name: AppRoutes.questionDetailName,
        builder: (context, state) =>
            QuestionDetailPage(questionId: state.pathParameters['questionId']!),
      ),
      GoRoute(
        path: AppRoutes.composePath,
        name: AppRoutes.composeName,
        builder: (context, state) => const ComposePage(),
      ),
      GoRoute(
        path: AppRoutes.practicePath,
        name: AppRoutes.practiceName,
        builder: (context, state) {
          // 组卷页通过 extra 传「快照 + 模式」；从"继续练习/深链"直接进来时没有 extra，
          // 由练习页自己 fetchSession。是否乱序不在这里定：读设置页的本机偏好。
          final args = state.extra is PracticeRouteArgs
              ? state.extra! as PracticeRouteArgs
              : null;
          return PracticePage(
            sessionId: state.pathParameters['sessionId']!,
            mode: args?.mode ?? PracticeMode.instant,
            initialSnapshot: args?.snapshot,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.practiceResultPath,
        name: AppRoutes.practiceResultName,
        builder: (context, state) => PracticeResultPage(
          sessionId: state.pathParameters['sessionId']!,
          // extra 的类型不受编译器保证，用 is 判断而不是硬转
          summary: state.extra is FinishSummary
              ? state.extra! as FinishSummary
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.recitePath,
        name: AppRoutes.reciteName,
        builder: (context, state) => const RecitePage(),
      ),
      GoRoute(
        path: AppRoutes.sessionReviewPath,
        name: AppRoutes.sessionReviewName,
        builder: (context, state) =>
            SessionReviewPage(sessionId: state.pathParameters['sessionId']!),
      ),
      // ---------- 考试 ----------
      // 列表页带页签（试卷库 / 我的考试），答题页与成绩单页是全屏的下一步。
      GoRoute(
        path: AppRoutes.examsPath,
        name: AppRoutes.examsName,
        builder: (context, state) => ExamListPage(
          initialTab: state.uri.queryParameters[AppRoutes.examsTabQuery],
        ),
      ),

      // 复习资料。入口在首页工作台，同样不占底部导航的位置（理由见 routes.dart）。
      GoRoute(
        path: AppRoutes.materialsPath,
        name: AppRoutes.materialsName,
        builder: (context, state) => const MaterialsPage(),
      ),
      GoRoute(
        path: AppRoutes.materialViewPath,
        name: AppRoutes.materialViewName,
        builder: (context, state) {
          // 资料本体随 extra 一起带过来，省一次往返；它不受编译器保证类型，
          // 所以用 is 判断而不是硬转（与考试那两条路由同款处理）。
          final material = state.extra;
          if (material is! MaterialBrief) return const _RouteNotFoundPage();
          return MaterialViewerPage(material: material);
        },
      ),
      GoRoute(
        path: AppRoutes.examAttemptPath,
        name: AppRoutes.examAttemptName,
        builder: (context, state) => ExamPage(
          attemptId: state.pathParameters['attemptId']!,
          // 开考那一跳会把刚拿到的快照一起带过来，省一次往返；
          // extra 的类型不受编译器保证，用 is 判断而不是硬转
          snapshot: state.extra is ExamSnapshot
              ? state.extra! as ExamSnapshot
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.examResultPath,
        name: AppRoutes.examResultName,
        builder: (context, state) =>
            ExamResultPage(attemptId: state.pathParameters['attemptId']!),
      ),
      // 成绩榜：全屏页（与考试页同款，不进 shell）。卷名从上一页带过来，
      // 加载期间标题不空着 —— 带不过来也只是标题退化成默认文案，不算错误。
      GoRoute(
        path: AppRoutes.paperLeaderboardPath,
        name: AppRoutes.paperLeaderboardName,
        builder: (context, state) => PaperLeaderboardPage(
          paperId: state.pathParameters['paperId']!,
          paperTitle: state.extra is String ? state.extra! as String : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.paperAnalysisPath,
        name: AppRoutes.paperAnalysisName,
        builder: (context, state) => PaperAnalysisPage(
          paperId: state.pathParameters['paperId']!,
          paperTitle: state.extra is String ? state.extra! as String : null,
        ),
      ),
      // 学情洞察：全屏页（不在底部导航里），入口在首页工作台
      GoRoute(
        path: AppRoutes.myInsightPath,
        name: AppRoutes.myInsightName,
        builder: (context, state) => const MyInsightPage(),
      ),
      // 学习画像：全屏页，入口在「我的 → 学习与成长」
      GoRoute(
        path: AppRoutes.learningProfilePath,
        name: AppRoutes.learningProfileName,
        builder: (context, state) => const LearningProfilePage(),
      ),
      // 设置：全屏页，入口在首页/我的 AppBar
      GoRoute(
        path: AppRoutes.settingsPath,
        name: AppRoutes.settingsName,
        builder: (context, state) => const SettingsPage(),
      ),
      // 快捷键指南：从设置页进入的整页（顶部搜索 + 分组列表）
      GoRoute(
        path: AppRoutes.shortcutsPath,
        name: AppRoutes.shortcutsName,
        builder: (context, state) => const ShortcutsPage(),
      ),
      // 学习提醒：从设置页进入的整页（开关 + 每日提醒时间）
      GoRoute(
        path: AppRoutes.reminderPath,
        name: AppRoutes.reminderName,
        builder: (context, state) => const ReminderSettingsPage(),
      ),
      // 登录设备管理：从设置页进入的整页（当前设备 + 强制下线）
      GoRoute(
        path: AppRoutes.devicesPath,
        name: AppRoutes.devicesName,
        builder: (context, state) => const DevicesPage(),
      ),
      // 错题详情：与题库详情分开，因为要多带"我当时的错答"（自读 RPC）
      GoRoute(
        path: AppRoutes.wrongQuestionDetailPath,
        name: AppRoutes.wrongQuestionDetailName,
        builder: (context, state) => WrongQuestionDetailPage(
          questionId: state.pathParameters['questionId']!,
        ),
      ),
      // AI 学习路径：全屏页，入口在首页工作台
      GoRoute(
        path: AppRoutes.learningPathPath,
        name: AppRoutes.learningPathName,
        builder: (context, state) => const LearningPathPage(),
      ),
      // 教学工具箱：全屏页，入口在首页工作台「复习资料」之后。
      // 倒计时是它的子路由，子路径必须是相对写法（不能写完整路径）。
      GoRoute(
        path: AppRoutes.toolsPath,
        name: AppRoutes.toolsName,
        builder: (context, state) => const ToolsPage(),
        routes: [
          GoRoute(
            path: 'countdown',
            name: AppRoutes.countdownName,
            builder: (context, state) => const CountdownPage(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.editProfilePath,
        name: AppRoutes.editProfileName,
        builder: (context, state) => const EditProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.feedbackPath,
        name: AppRoutes.feedbackName,
        builder: (context, state) => const FeedbackPage(),
      ),
      // 修改密码要求已登录，所以**不进 _publicPaths**（进去会被"已登录访问公开页"弹回首页）
      GoRoute(
        path: AppRoutes.changePasswordPath,
        name: AppRoutes.changePasswordName,
        builder: (context, state) => const ChangePasswordPage(),
      ),
    ],
    errorBuilder: (context, state) => const _RouteNotFoundPage(),
  );
}

class _RouteNotFoundPage extends StatelessWidget {
  const _RouteNotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('页面不存在')),
      body: EmptyState(
        icon: Icons.explore_off_outlined,
        // 2026-12-01：404 用沉思熊猫，比空图标更有"找不着"的语气。
        illustration: const AppPanda(asset: AppPandas.thoughtful, size: 140),
        title: '没有找到这个页面',
        message: '链接可能已失效，或内容已被移除。',
        action: FilledButton(
          onPressed: () => context.go(AppRoutes.homePath),
          child: const Text('回到首页'),
        ),
      ),
    );
  }
}
