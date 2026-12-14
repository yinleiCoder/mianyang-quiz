// 试卷成绩榜：全班 / 全校 / 全市 / 全省四档（0086 加的全省，同时把"全市"收成真按市筛）。
//
// 全屏页（在 StatefulShellRoute 之外，与考试页同款）：入口在成绩单与试卷库列表，
// 不占底部导航的位置（5 个 tab 已满，与考试/复习资料同一个判断）。
//
// 数据一次取齐（paper_leaderboard 一个 RPC 回全部：榜单、我的位置、统计、附近段），
// 切档 = 换 p_scope 重新取一次 —— 服务端按调用者身份夹范围（resolve_paper_scope）。
// 0173 起教师班级来自「本校班级」级联选择（不再按任教专业限制），
// 学生仍不显示选择器（scope=class 由服务端夹到自己班）。
//
// 排版拆成模块私有组件（页面本体只负责取数与编排），守住 200 行上限。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/analytics/state/paper_scope_controller.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/class_scope_picker.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/leaderboard_content.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/paper_scope_bar.dart';
import 'package:provider/provider.dart';

class PaperLeaderboardPage extends StatefulWidget {
  const PaperLeaderboardPage({
    super.key,
    required this.paperId,
    this.paperTitle,
  });

  final String paperId;

  /// 卷名（从上一页带过来，省一次往返）：加载期间标题不空着。
  final String? paperTitle;

  @override
  State<PaperLeaderboardPage> createState() => _PaperLeaderboardPageState();
}

class _PaperLeaderboardPageState extends State<PaperLeaderboardPage> {
  AsyncValue<PaperLeaderboard> _state = const AsyncLoading();
  LeaderboardScopeKey _scope = LeaderboardScopeKey.classScope;
  PaperScopeController? _scopeController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scopeController != null) return;
    final profile = context.read<AuthStore>().profile;
    if (profile == null) return;
    final controller = PaperScopeController(
      analytics: context.read<AnalyticsRepository>(),
      users: context.read<UserRepository>(),
      profile: profile,
    );
    _scopeController = controller;
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap(controller));
  }

  @override
  void dispose() {
    _scopeController?.dispose();
    super.dispose();
  }

  Future<void> _bootstrap(PaperScopeController controller) async {
    if (controller.isStaff) {
      await controller.load(paperId: widget.paperId);
      if (!mounted) return;
      if (controller.classId == null) _scope = LeaderboardScopeKey.school;
    }
    if (mounted) await _load();
  }

  Future<void> _load() async {
    setState(() => _state = const AsyncLoading());
    final controller = _scopeController;
    final classId = controller != null && controller.isStaff
        ? controller.classId
        : null;
    try {
      final data = await context.read<AnalyticsRepository>().fetchLeaderboard(
        paperId: widget.paperId,
        scope: _scope,
        classId: classId,
      );
      if (!mounted) return;
      setState(() => _state = AsyncData(data));
    } catch (error) {
      if (!mounted) return;
      setState(() => _state = AsyncFailure(mapError(error)));
    }
  }

  void _switchScope(LeaderboardScopeKey key) {
    if (key == _scope) return;
    final controller = _scopeController;
    if (key == LeaderboardScopeKey.classScope &&
        controller != null &&
        controller.isStaff &&
        controller.classId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('本校暂无可选班级，请先绑定学校或联系学校管理员')));
      return;
    }
    setState(() => _scope = key);
    _load();
  }

  void _onSchoolChanged(String id) {
    final controller = _scopeController!;
    controller.selectSchool(id);
    setState(() {
      _scope = controller.classId == null
          ? LeaderboardScopeKey.school
          : LeaderboardScopeKey.classScope;
    });
    _load();
  }

  void _onClassChanged(String id) {
    _scopeController!.selectClass(id);
    setState(() => _scope = LeaderboardScopeKey.classScope);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.select<AuthStore, Profile?>((auth) => auth.profile);
    final controller = _scopeController;
    if (profile == null || controller == null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.paperTitle ?? '成绩排行')),
        body: const LoadingState(message: '正在加载档案…'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.paperTitle ?? '成绩排行')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppMetrics.pagePadding.r,
                AppMetrics.pagePadding.r,
                AppMetrics.pagePadding.r,
                0,
              ),
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => PaperScopeBar(
                  scopes: LeaderboardScopeKey.values,
                  scope: _scope,
                  onScopeChanged: _switchScope,
                  picker:
                      controller.isStaff &&
                          _scope == LeaderboardScopeKey.classScope
                      ? ClassScopePicker(
                          schools: controller.schools,
                          classes: controller.classes,
                          schoolId: controller.schoolId,
                          classId: controller.classId,
                          onSchoolChanged: _onSchoolChanged,
                          onClassChanged: _onClassChanged,
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: AsyncView<PaperLeaderboard>(
                state: _state,
                loadingMessage: '正在取榜单…',
                onRetry: _load,
                builder: (board) => LeaderboardContent(board: board),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
