// 工作台（首页）：学情总览 + 继续练习入口 + 平台规模 + 遗忘曲线。
//
// 数据全部来自 practice_dashboard 一次 RPC（DashboardStore 持有一份，练习与收藏会让它刷新）。
// 本页**不自己取数**，只读 Store —— 这样交卷后回到首页，数字已经是新的。
//
// 2026-12-01：整页改成 CustomScrollView + Sliver（用户要求「首页全部使用 sliver」）。
// 原来的 SingleChildScrollView + Column 拆到 widgets/home_dashboard_slivers.dart；
// 加载/失败用 SliverFillRemaining，AppBar 换成 pinned SliverAppBar（左侧放新 logo）。
//
// 游戏化只做有数据支撑的部分：连续打卡、今日进度、累计正确率、近 12 周热力图。
// 不编造经验值/等级/体力——后端没有这些数据，编出来的数字不可信也不可比。

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/home/widgets/home_dashboard_slivers.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  AuthStore? _auth;
  bool _profilePrefetched = false;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthStore>();
    _auth!.addListener(_maybePrefetchLearningProfile);
    // 进页面刷新一次；不阻塞首帧（Store 里有旧数据就先显示旧的）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DashboardStore>().refresh(silent: true);
      // 只读签到月历，不再自动打卡（2026-11-30：完成练习后由结果页弹窗签到）。
      context.read<CheckinStore>().loadMonth(DateTime.now());
      _maybePrefetchLearningProfile();
    });
  }

  /// 学生档案一到就预热学习画像（BKT 单次 0.4–2s）。
  ///
  /// 与首页看板**并行**，而不是等看板回来、画像区块挂载后再发；仓储有 8 分钟
  /// 缓存，学习画像详情页 / 学习路径页随后打开会直接命中。
  /// 教师/待审核不发——与 build 里的 isStudent 同口径。
  void _maybePrefetchLearningProfile() {
    if (_profilePrefetched || !mounted) return;
    final auth = _auth;
    if (auth == null ||
        auth.profile == null ||
        auth.identity != Identity.student) {
      return;
    }
    _profilePrefetched = true;
    unawaited(
      context.read<LearningRepository>().fetchLearningProfile().then(
        (_) {},
        onError: (Object _) {},
      ),
    );
  }

  @override
  void dispose() {
    _auth?.removeListener(_maybePrefetchLearningProfile);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // select 而不是 watch：两个 Store 都是全局的。watch 整店会让首页——连同里面的
    // 趋势图（fl_chart 是带 150ms 隐式动画的组件）——因为无关的状态变化重建一次，
    // 比如 AuthStore 每次 _run 都会通知两次（busy 置位、复位）。
    final state = context.select<DashboardStore, AsyncValue<PracticeDashboard>>(
      (store) => store.state,
    );
    final name = context.select<AuthStore, String>((auth) => auth.displayName);
    // 学习画像是学生数据（0128 student_learning_profile）：教师/待审核教师不显示，
    // 与「我的」页（profile_page.dart）同一口径。
    final isStudent = context.select<AuthStore, bool>(
      (auth) => auth.identity == Identity.student,
    );

    return Scaffold(
      // 不再套 SafeArea：SliverAppBar 自己处理状态栏 inset，内容区在 sliver 末尾留底部安全区。
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            // 顶部放新 logo（2026-12-01 换品牌后，窄屏此前看不到 logo）。
            leading: const Center(child: BrandMark(size: 24)),
            title: Text(
              '你好，$name',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              Semantics(
                container: true,
                child: IconButton(
                  tooltip: '设置',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => safePush(context, AppRoutes.settingsPath),
                ),
              ),
            ],
          ),
          AsyncSliverView<PracticeDashboard>(
            state: state,
            loadingMessage: '正在加载学情…',
            onRetry: () => context.read<DashboardStore>().refresh(),
            sliverBuilder: (dashboard) => HomeDashboardSlivers(
              dashboard: dashboard,
              isStudent: isStudent,
            ),
          ),
        ],
      ),
    );
  }
}
