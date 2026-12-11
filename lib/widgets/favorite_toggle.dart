// 收藏按钮的动作（切换 + toast）与星标口径（图标 + 颜色）。
//
// 为什么是独立函数而不是各页写一遍：收藏按钮出现在题库列表、题目详情、练习反馈条
// 三处，文案（已收藏 / 已取消收藏）与失败处理必须逐字一致，
// 否则用户会以为在不同页面点击效果不同。
//
// **为什么 toggle 是回调参数，而不是在这里 context.read<FavoriteStore>()**：
// 本文件在 widgets/，那一层禁止 import state/（AGENTS.md 二）。
// 那把"谁能切换收藏"交给调用方传进来，本函数只负责"怎么提示"——
// 共享 UI 只收数据与回调，正是这条分层规则想要的形状。
//
// await 之前先把 messenger 取出来：这样 await 之后不再碰 context，
// 天然满足 use_build_context_synchronously，调用方也不必再判 mounted。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';

Future<void> toggleFavoriteWithToast(
  BuildContext context, {
  required String questionId,
  required Future<bool> Function(String questionId) toggle,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final favorite = await toggle(questionId);
    messenger.showSnackBar(
      SnackBar(content: Text(favorite ? '已收藏' : '已取消收藏')),
    );
  } on AppException catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(error.message)));
  }
}

/// 收藏星标的统一图标：已收藏实心、未收藏空心。
///
/// 题库列表、题目详情、刷题底栏、收藏列表都从这里取；
/// 评论点赞的心形与退出面板的「保留进度」书签不归这条口径管。
IconData favoriteStarIcon(bool isFavorite) =>
    isFavorite ? Icons.star : Icons.star_border;

/// 收藏星标的统一颜色：已收藏恒为语义红；未收藏用调用方给的中性色，
/// null = 继承外层 IconTheme。
Color? favoriteStarColor(
  BuildContext context, {
  required bool isFavorite,
  Color? unfavoritedColor,
}) => isFavorite ? context.semantic.favorite : unfavoritedColor;
