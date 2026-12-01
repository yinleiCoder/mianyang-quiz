// 「开始练习」这个动作的完整流程，从组卷页的按钮里抽出来。
//
// 抽出来的理由是它已经不只一步了：等看板 → 处理进行中的会话 → 组卷 → 处理「今天练完了」→
// 进练习页。堆在组卷页的 _start() 里会把那个本来只管"选什么练"的页面撑爆
//（AGENTS.md 三：单文件 ≤200 行，上个版本练习页涨到 1379 行就是这么来的）。
//
// 返回 true = 已经跳进练习页（调用方不要再动状态）。默认 replace=true 会把当前页
// 替换成练习页；学习路径这类"练习完还要回来刷新"的页面传 replace=false，改用 push，
// 返回时由 RouteAware 的 didPopNext 重新拉数据。
// false = 停在原页（用户取消、或今天没题可练）。
//
// **它自己弹提示与报错**：这些后果（进行中会话将被作废、今天练完了、抽不到题）
// 都只有在这里才知道，回抛给页面再弹一次等于把同一个判断写两遍。

import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/pages/compose/widgets/active_session_banner.dart';
import 'package:mianyang_quiz/pages/compose/widgets/nothing_due_sheet.dart';
import 'package:provider/provider.dart';

Future<bool> startPracticeFlow(
  BuildContext context, {
  required PracticeDraftStore draft,
  bool replace = true,
}) async {
  // 看板还没到手就先等它一次。**没有这张看板就看不见进行中的会话**，
  // 而开始新练习会把那场练习静默作废 —— 冷启动直奔组卷页时（看板还挂在
  // 第一个请求上）正好落在这个窗口里。宁可多等一个往返，也不能在用户
  // 不知情时丢掉进度。
  //
  // 「看板有数据但已经过期」这一种窗口仍在（静默刷新失败时 Store 会保留旧数据）。
  // 兜它的是练习页那一侧：会话被作废之后再打开看到的是「已作废」，而不是接着答题。
  final dashboard = context.read<DashboardStore>();
  if (dashboard.data == null) await dashboard.refresh(silent: true);
  if (!context.mounted) return false;

  final active = dashboard.data?.activeSession;
  if (active != null) {
    final choice = await showActiveSessionBanner(context, active);
    if (!context.mounted || choice == null) return false;
    if (choice == ActiveSessionChoice.resume) {
      if (replace) {
        context.pushReplacement(AppRoutes.practiceOf(active.sessionId));
      } else {
        unawaited(context.push(AppRoutes.practiceOf(active.sessionId)));
      }
      return true;
    }
    // 重新开始：继续往下走，服务端会作废旧会话
  }

  final repository = context.read<PracticeRepository>();
  try {
    // sequential 这个开关只改一件事：走哪个 RPC（见 practice_repository.startSession）。
    // 顺序练习那条**没有"今天该练的都练完了"**——它不看到期与当日额度，
    // 所以下面那支分支对它永远不会命中，不必单独写一遍流程。
    var outcome = await repository.startSession(
      filter: draft.filter,
      limit: draft.limit,
      source: draft.source,
      sequential: draft.mode == PracticeMode.sequential,
      // 讲练从第几道开始由轮次决定（0095）；其余模式这个参数根本不发出去。
      offset: draft.offset,
      // 批量选题：题库里勾出来的那几道。为空就是按筛选条件抽（服务端 p_question_ids
      // 为 null 时才走条件分支）。
      questionIds: draft.questionIds,
    );
    if (!context.mounted) return false;

    // 今天该练的都练完了（0069）：服务端一道都没发，也没建会话。
    // 面板上那个「仍然加练」就是带开关再调一次 —— 只有学生自己按了才放宽到重复。
    if (outcome is PracticeNothingDue) {
      final again = await showNothingDueSheet(context, outcome);
      if (!context.mounted || !again) return false;
      outcome = await repository.startSession(
        filter: draft.filter,
        limit: draft.limit,
        source: draft.source,
        allowSameDay: true,
      );
      if (!context.mounted) return false;
      if (outcome is! PracticeStarted) {
        // 加练之后仍然一道都发不出来。正常到不了（加练的含义就是"今天练过的也发"），
        // 留着是为了不让按钮永远卡在 loading 上。
        return false;
      }
    }
    if (outcome is! PracticeStarted) return false;
    // 提升后的快照单独存一份：下面的闭包（registerMode）里类型提升不生效
    final snapshot = outcome.snapshot;

    // 服务端刚告诉我们这一轮实际落在哪、以及符合条件的题共多少道（0095）。
    // 记回草稿：结果页的「上一轮 / 下一轮」要按它算边界，回组卷页时也该停在同一个轮次上。
    // 非顺序模式返回的是默认值（0 / null），正好把轮次清干净。
    draft.setRoundInfo(
      offset: snapshot.offset,
      totalAvailable: snapshot.totalAvailable,
    );

    // 把练习方式记到会话上（0144）。进入练习页时已经通过 PracticeRouteArgs.mode
    // 把本轮模式带过去了，**页面不再依赖这次写库**；所以批量练习不再 await——
    // 省掉开始练习的第三跳。顺序讲练仍 await（0090 的语义更重要，且不是高频路径）。
    // 即时练习是服务端的默认值，不必多打一次；失败也不挡流程——
    // 最坏情况是「续练/换设备」按即时模式兜底，与 0144 之前的行为一致。
    Future<void> registerMode() async {
      try {
        await repository.saveProgress(
          sessionId: snapshot.sessionId,
          mode: draft.mode.wire,
        );
      } catch (error) {
        debugPrint('登记练习方式失败（续练会按默认模式兜底）：$error');
      }
    }

    if (draft.mode != PracticeMode.instant) {
      if (draft.mode == PracticeMode.sequential) {
        await registerMode();
        if (!context.mounted) return false;
      } else {
        unawaited(registerMode());
      }
    }

    // 看板刷新不 await：练习页根本不显示看板，交卷后的结果页还会再刷一次。
    // 等它等于把一次 practice_dashboard RPC 塞进「开始练习」的等待路径，
    // 用户多等一个往返才进题。refresh 自己吞掉异常，这里不会产生未处理的错误。
    // force：刚开了一轮新练习，「进行中会话」变了，不能被 45 秒保鲜期挡住。
    unawaited(context.read<DashboardStore>().refresh(silent: true, force: true));
    // 快照随路由带过去：练习页首帧直接出题，不再打一次 get_practice_session。
    final args = PracticeRouteArgs(snapshot: snapshot, mode: draft.mode);
    if (replace) {
      context.pushReplacement(
        AppRoutes.practiceOf(snapshot.sessionId),
        extra: args,
      );
    } else {
      unawaited(
        context.push(
          AppRoutes.practiceOf(snapshot.sessionId),
          extra: args,
        ),
      );
    }
    return true;
  } catch (error) {
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      // 不要插值原始异常：AppException.toString() 是 '$runtimeType: $message'，
      // 用户会看到「ServerException: …」而不是给用户看的那句中文。
      SnackBar(content: Text(mapError(error).message)),
    );
    return false;
  }
}
