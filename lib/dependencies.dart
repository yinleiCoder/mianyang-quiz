// 依赖装配：把 SupabaseClient 展开成仓储、服务与 Store，供 MultiProvider 注册。
//
// 为什么单独一个文件而不是塞进 main.dart 或 app.dart：
//   · main.dart 要保持极短（入口一旦开始长东西就说明有依赖没归位）
//   · app.dart 只该关心"怎么渲染"
//   装配是第三件事，放这里。
//
// 依赖方向：仓储/服务只依赖 client，Store 依赖仓储/服务。
// 页面通过 context.read<Xxx>() 取，**不在 widget 里 new**（AGENTS.md 约定）。

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';

class AppDependencies {
  AppDependencies._(this.client)
    : authService = AuthService(client),
      userRepository = UserRepository(client),
      profileBackgroundRepository = ProfileBackgroundRepository(client),
      subjectRepository = SubjectRepository(client),
      questionRepository = QuestionRepository(client),
      questionReportRepository = QuestionReportRepository(client),
      questionCommentRepository = QuestionCommentRepository(client),
      passwordRepository = PasswordRepository(client),
      practiceRepository = PracticeRepository(client),
      statsRepository = StatsRepository(client),
      listRepository = ListRepository(client),
      favoriteRepository = FavoriteRepository(client),
      feedbackRepository = FeedbackRepository(client),
      paperRepository = PaperRepository(client),
      analyticsRepository = AnalyticsRepository(client),
      learningRepository = LearningRepository(client),
      materialRepository = MaterialRepository(client),
      checkinRepository = CheckinRepository(client),
      // **必须给 Dio 配超时**：Dio 默认 connect/receive 都是"永不超时"。
      // 清单只有几十 KB，8 秒足够；不加的话，跨境网络一卡，"检查更新"就永远转圈。
      appUpdateRepository = AppUpdateRepository(
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 8),
          ),
        ),
      ),
      ossUploadService = OssUploadService(client),
      // 下载用独立的 Dio：与 appUpdateRepository 一样是"拿别人的东西"，
      // 不该跟 OSS 直传共用（那个带签名相关的拦截器与超时设置）。
      // receiveTimeout 是**块间空闲**上限（不是总时长）：资料最大 2GB，
      // 只要还在持续下载就不会被 30 秒腰斩。
      materialDownloadService = MaterialDownloadService(
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 30),
          ),
        ),
      ),
      sfxService = SfxService(),
      notificationService = NotificationService(),
      deviceService = DeviceService(client),
      examDraftService = ExamDraftService(),
      questionPdfService = QuestionPdfService();

  /// 由 bootstrap() 在 Supabase.initialize 之后调用。
  ///
  /// [themeStore] 由 bootstrap **先 load() 再传进来**（理由见 theme_store.dart 文件头：
  /// 外观偏好要在第一帧之前就位，否则深色用户会看到一帧白闪）。
  /// 不传时自建一个默认值，方便测试与其它调用方。
  factory AppDependencies.create(
    SupabaseClient client, {
    ThemeStore? themeStore,
  }) {
    final deps = AppDependencies._(client);
    deps.authStore = AuthStore(deps.authService, deps.userRepository);
    deps.dashboardStore = DashboardStore(deps.statsRepository);
    deps.favoriteStore = FavoriteStore(deps.favoriteRepository);
    deps.practiceDraftStore = PracticeDraftStore();
    deps.checkinStore = CheckinStore(deps.checkinRepository);
    deps.updateStore = UpdateStore(deps.appUpdateRepository);
    deps.themeStore = themeStore ?? ThemeStore();
    deps.reminderStore = ReminderStore(deps.notificationService);
    return deps;
  }

  final SupabaseClient client;

  final AuthService authService;
  final UserRepository userRepository;

  /// 「我的」页背景图写库（0156）。读走 UserRepository 的 background_url，
  /// 写单独成类，避免把已贴 200 行红线的 user_repository 撑大。
  final ProfileBackgroundRepository profileBackgroundRepository;
  final SubjectRepository subjectRepository;
  final QuestionRepository questionRepository;

  /// 题目纠错（学生 → 本题作者）。与 feedbackRepository 是两回事：
  /// 那边的收件人是系统管理员且没有回复闭环，这个有（见仓库文件头）。
  final QuestionReportRepository questionReportRepository;

  /// 题目公开评论（0155）。只挂在刷题页的评论按钮上，写路径全走 RPC。
  final QuestionCommentRepository questionCommentRepository;

  /// 找回密码（未登录自助重置）。走 RPC 而不是 Auth SDK —— 理由见仓储文件头。
  final PasswordRepository passwordRepository;
  final PracticeRepository practiceRepository;
  final StatsRepository statsRepository;
  final ListRepository listRepository;
  final FavoriteRepository favoriteRepository;
  final FeedbackRepository feedbackRepository;
  final PaperRepository paperRepository;

  /// 成绩榜（试卷维度的聚合读，与作答写路径分开，理由见仓储文件头）。
  final AnalyticsRepository analyticsRepository;

  /// AI 学习路径（BKT 画像 / 推荐练习，只读）。
  final LearningRepository learningRepository;
  final MaterialRepository materialRepository;

  /// 每日打卡与今日目标（云端）。
  final CheckinRepository checkinRepository;
  final AppUpdateRepository appUpdateRepository;
  final OssUploadService ossUploadService;
  final SfxService sfxService;

  /// 本机通知（学习提醒）。只在 Android 生效，见 notification_service.dart。
  final NotificationService notificationService;

  /// 登录设备管理（注册 / 列举 / 下线，0159）。
  final DeviceService deviceService;

  /// 考试作答的本机暂存。**不是 Store**：它不通知任何人，只是一处本地读写
  /// （服务端要等交卷才存答案，中途退出只能靠它，见 exam_draft_service.dart）。
  final ExamDraftService examDraftService;
  final QuestionPdfService questionPdfService;
  final MaterialDownloadService materialDownloadService;

  /// 跨页 Store。赋值在 create() 里完成（它们彼此之间与仓储有依赖顺序）。
  late final AuthStore authStore;
  late final DashboardStore dashboardStore;
  late final FavoriteStore favoriteStore;
  late final PracticeDraftStore practiceDraftStore;

  /// 本机显示偏好（跨会话记住）：练习 / 题库分页 / 「我的」页头部是否固定。
  /// 三者不依赖仓储，直接在声明处建好。
  final PracticePrefsStore practicePrefsStore = PracticePrefsStore();
  final BankPrefsStore bankPrefsStore = BankPrefsStore();
  final ProfilePrefsStore profilePrefsStore = ProfilePrefsStore();

  /// 每日打卡（首页打卡区、今日目标）与版本更新（启动弹窗、我的页红点）。
  late final CheckinStore checkinStore;
  late final UpdateStore updateStore;

  /// 外观偏好（主题色 + 明暗）。**由 bootstrap 先 load() 再建**，见 create() 的注释。
  late final ThemeStore themeStore;

  /// 学习提醒（开关 + 每日时间）。首帧后再 load()，见 startSession()。
  late final ReminderStore reminderStore;

  /// 启动会话恢复。**不 await**：拉档案要走网络，等它会让首屏白屏；
  /// 路由守卫已经在 isReady 为 false 时挂起，页面自己显示加载态即可。
  void startSession() {
    authStore.bootstrap();
    // 看板与档案**并行预取**（互不依赖）。只在会话已就绪时发：recoverSession()
    // 不 await，冷启动此刻可能没有会话，以 anon 调 practice_dashboard 会 42501；
    // 未登录/未恢复时跳过，登录后首页 post-frame 会补拉。
    if (authStore.isSignedIn) dashboardStore.refresh(silent: true);
    // 音效与上面三个本机偏好都存本地，启动时恢复一次（失败保持默认）
    sfxService.load();
    practicePrefsStore.load();
    bankPrefsStore.load();
    profilePrefsStore.load();
    // 学习提醒要拿时区、建通知通道：平台通道在 runApp 之前不保证可用，
    // 所以放到首帧之后再恢复排期（读偏好本身是本地操作）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(reminderStore.load());
    });
  }

  void dispose() {
    authStore.dispose();
    dashboardStore.dispose();
    favoriteStore.dispose();
    practiceDraftStore.dispose();
    practicePrefsStore.dispose();
    bankPrefsStore.dispose();
    profilePrefsStore.dispose();
    checkinStore.dispose();
    updateStore.dispose();
    themeStore.dispose();
    reminderStore.dispose();
    sfxService.dispose();
  }
}
