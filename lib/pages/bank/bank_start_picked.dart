// 带着题库里勾选的题去组卷页开一次顺序讲练。
//
// 2026-12-02 从 bank_page.dart 抽出来：页面本体已经贴到 200 行红线（AGENTS.md 三）。
// 这也不是"页面的状态"——它是离开题库页时的导航动作。
//
// **不在题库页直接开练**：开练那一步（等看板、处理进行中的会话、今天练完了的
// 重试）在组卷页那一侧，而 pages/bank 不准 import pages/compose（跨模块复用必须上提，
// 见 AGENTS.md 二）。顺带也让教师在组卷页确认一遍"这次只讲这 N 道"，再按开始。

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:provider/provider.dart';

void startPickedPractice(BuildContext context, List<String> questionIds) {
  final draft = context.read<PracticeDraftStore>();
  draft.setMode(PracticeMode.sequential);
  draft.setPickedQuestions(questionIds);
  context.push(AppRoutes.composePath);
}
