// 试题分析：这份卷子每道题全班（或全校/全市/全省）答得怎么样。
//
// 与网页端的 `/papers/[id]/board?tab=questions` 是同一份数据（paper_question_stats，0078），
// 手机上的呈现不同：一题一张可折叠卡片（摘要给正确率，点开看选项分布与错答名单）。
//
// **学生只在自己出分后才拿得到这份数据**（服务端 42501）——选项分布 + 标准答案合起来
// 就是答案本身。教师/管理员（0173 起）可看任意已入库试卷，但只能看**本校**范围：
// 分析页对非管理员教师只显示「全班 / 全校」，班级来自本校班级级联选择。
//
// 题干不在这里（服务端不下发题干，返回体只有计数与姓名）：对着题号回成绩单看原题。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/analytics/state/paper_scope_controller.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/class_scope_picker.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/paper_scope_bar.dart';
import 'package:mianyang_quiz/pages/analytics/widgets/question_stats_view.dart';
import 'package:provider/provider.dart';

class PaperAnalysisPage extends StatefulWidget {
  const PaperAnalysisPage({super.key, required this.paperId, this.paperTitle});

  final String paperId;

  /// 卷名（从上一页带过来，省一次往返）：加载期间标题不空着。
  final String? paperTitle;

  @override
  State<PaperAnalysisPage> createState() => _PaperAnalysisPageState();
}

class _PaperAnalysisPageState extends State<PaperAnalysisPage> {
  AsyncValue<PaperQuestionStats> _state = const AsyncLoading();
  LeaderboardScopeKey _scope = LeaderboardScopeKey.classScope;
  PaperScopeController? _scopeController;

  List<LeaderboardScopeKey> get _scopes {
    final controller = _scopeController;
    if (controller != null && controller.isStaff && !controller.isAdmin) {
      return const [LeaderboardScopeKey.classScope, LeaderboardScopeKey.school];
    }
    return LeaderboardScopeKey.values;
  }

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
      final data = await context.read<AnalyticsRepository>().fetchQuestionStats(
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
    if (key == _scope || !_scopes.contains(key)) return;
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
        appBar: AppBar(title: Text(widget.paperTitle ?? '试题分析')),
        body: const LoadingState(message: '正在加载档案…'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.paperTitle ?? '试题分析')),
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
                  scopes: _scopes,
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
              child: AsyncView<PaperQuestionStats>(
                state: _state,
                loadingMessage: '正在取分析…',
                onRetry: _load,
                errorTitle: '看不了这份分析',
                builder: (stats) => QuestionStatsView(stats: stats),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
