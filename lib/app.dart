// 应用根：依赖注册、主题、屏幕适配、路由挂载。
//
// 层序不能颠倒：
//   MultiProvider（依赖）
//     └ ScreenUtilInit（设计稿尺寸与缩放开关）
//         └ MaterialApp.router（主题在这里构建 —— 主题里用了 .r/.sp，
//                              必须在 ScreenUtilInit 之下求值，否则抛 LateInitializationError）
//
// 关于 UI 库：theme 与 MaterialApp 都来自 material_ui。
// 必须与 go_router 18 依赖的是同一个包，否则路由转场静默失效（见 AGENTS.md 第一条）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/bootstrap.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/session_device_guard.dart';
import 'package:mianyang_quiz/session_scoped_reset.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:provider/provider.dart';

/// 应用名。主壳与"起不来"提示页共用一处 —— 两处各写一份必然会漂移
/// （桌面端窗口标题、任务栏、任务管理器读的都是它）。
const _appTitle = '职教高考联盟';

class MianyangQuizApp extends StatefulWidget {
  const MianyangQuizApp({super.key, required this.startup});

  final StartupResult startup;

  @override
  State<MianyangQuizApp> createState() => _MianyangQuizAppState();
}

class _MianyangQuizAppState extends State<MianyangQuizApp> {
  GoRouter? _router;

  @override
  void initState() {
    super.initState();
    final deps = widget.startup.deps;
    if (deps != null) {
      // 守卫要监听登录态，所以路由必须拿到 AuthStore
      _router = createAppRouter(deps.authStore);
    }
  }

  @override
  void dispose() {
    _router?.dispose();
    widget.startup.deps?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.startup.deps;
    final router = _router;

    return ScreenUtilInit(
      designSize: designSize,
      // 字号取宽高缩放中较小的那个，避免窄屏上字被撑得过大
      minTextAdapt: true,
      // 分屏（Windows 窗口并排 / 平板浮窗）时按分屏后的尺寸计算
      splitScreenMode: true,
      // 桌面端必须在这两个参数上关掉缩放：ScreenUtilInit 初始化时会用它们
      // 覆盖全局设置，只在 bootstrap 里调 ScreenUtil.enableScale 是无效的
      enableScaleWH: screenScaleEnabled,
      enableScaleText: screenScaleEnabled,
      builder: (context, child) => deps == null || router == null
          ? _StartupMessage(failure: widget.startup.failure)
          : MultiProvider(
              providers: [
                // 数据层：仓储与服务
                Provider.value(value: deps.userRepository),
                Provider.value(value: deps.subjectRepository),
                Provider.value(value: deps.questionRepository),
                Provider.value(value: deps.questionReportRepository),
                Provider.value(value: deps.questionCommentRepository),
                Provider.value(value: deps.practiceRepository),
                Provider.value(value: deps.statsRepository),
                Provider.value(value: deps.listRepository),
                Provider.value(value: deps.favoriteRepository),
                Provider.value(value: deps.feedbackRepository),
                // 密码（忘记密码的自助重置 / 已登录改密）：页面直接用，
                // 不进 AuthStore —— 理由见仓储文件头
                Provider.value(value: deps.passwordRepository),
                Provider.value(value: deps.paperRepository),
                Provider.value(value: deps.analyticsRepository),
                Provider.value(value: deps.learningRepository),
                Provider.value(value: deps.materialRepository),
                Provider.value(value: deps.materialDownloadService),
                Provider.value(value: deps.checkinRepository),
                Provider.value(value: deps.profileBackgroundRepository),
                Provider.value(value: deps.appUpdateRepository),
                Provider.value(value: deps.ossUploadService),
                Provider.value(value: deps.questionPdfService),
                // 考试作答的本机暂存：不是 Store，只是页面要按依赖注入取到的服务
                Provider.value(value: deps.examDraftService),
                Provider.value(value: deps.deviceService),
                ChangeNotifierProvider.value(value: deps.sfxService),
                // 跨页状态：只有这四个进全局
                ChangeNotifierProvider.value(value: deps.authStore),
                ChangeNotifierProvider.value(value: deps.dashboardStore),
                ChangeNotifierProvider.value(value: deps.favoriteStore),
                ChangeNotifierProvider.value(value: deps.practiceDraftStore),
                // 本机偏好：练习 / 题库分页 / 「我的」页头部是否固定
                ChangeNotifierProvider.value(value: deps.practicePrefsStore),
                ChangeNotifierProvider.value(value: deps.bankPrefsStore),
                ChangeNotifierProvider.value(value: deps.profilePrefsStore),
                // 打卡（首页打卡区）与版本更新（启动弹窗 / 我的页红点）
                ChangeNotifierProvider.value(value: deps.checkinStore),
                ChangeNotifierProvider.value(value: deps.updateStore),
                // 外观偏好（主题色 + 明暗）：改了要整棵树重画，必然进全局
                ChangeNotifierProvider.value(value: deps.themeStore),
                // 学习提醒（开关 + 每日时间），设置页读写
                ChangeNotifierProvider.value(value: deps.reminderStore),
              ],
              // MaterialApp 必须在这里**用 Provider 之下的 context 构建**：
              // 外观偏好一变就要换 theme/themeMode 重建主题。拿上面那个 context 直接读
              // 是读不到的（Provider 还没包上来），所以套一层 Builder。
              child: Builder(
                builder: (context) {
                  final appearance = context.watch<ThemeStore>();
                  return SessionScopedReset(
                    child: SessionDeviceGuard(
                      child: MaterialApp.router(
                        title: _appTitle,
                        theme: AppTheme.light(seed: appearance.seed),
                        darkTheme: AppTheme.dark(seed: appearance.seed),
                        // 映射到 Flutter 的 ThemeMode 只在这一处发生（Store 那边是 UI 无关的枚举）
                        themeMode: appearance.mode.flutter,
                        routerConfig: router,
                        debugShowCheckedModeBanner: false,
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

/// 起不来时的提示页。把原因摆到台面上——最常见的是 config/dev.json 没填。
class _StartupMessage extends StatelessWidget {
  const _StartupMessage({required this.failure});

  final String? failure;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: _appTitle,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      debugShowCheckedModeBanner: false,
      // 取色必须放在 MaterialApp **之下**。本方法拿到的 context 在 MaterialApp 之上，
      // Theme.of 在那里查不到刚传下去的 AppTheme，只会回落到兜底主题——
      // 表现是提示页的图标/文字颜色与全站品牌色不一致，而且不报错。
      home: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.settings_suggest_outlined,
                        size: 56,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text('需要先完成配置', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 12),
                      Text(
                        failure ?? '启动失败，请检查配置后重试。',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
