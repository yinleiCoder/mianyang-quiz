// 刷题页的收藏按钮（心形）。状态来自全局 FavoriteStore，点击带 toast。
//
// 从 PracticeBottomBar 抽出来：收藏状态与回调本来就是一处读取，
// 抽成组件后三个底部条（作答 / 反馈 / 批量）可以共用同一枚按钮。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:provider/provider.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_icon_action.dart';

class PracticeFavoriteButton extends StatelessWidget {
  const PracticeFavoriteButton({
    super.key,
    required this.questionId,
    this.color,
  });

  final String questionId;

  /// 反馈条上的前景色；null 时按收藏状态取主色/中性色。
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isFavorite = context.select<FavoriteStore, bool>(
      (store) => store.isFavorite(questionId),
    );
    return PracticeIconAction(
      icon: isFavorite ? Icons.favorite : Icons.favorite_border,
      tooltip: isFavorite ? '取消收藏' : '收藏本题',
      color: color ?? (isFavorite ? scheme.primary : null),
      onPressed: () => toggleFavoriteWithToast(
        context,
        questionId: questionId,
        toggle: context.read<FavoriteStore>().toggle,
      ),
    );
  }
}
