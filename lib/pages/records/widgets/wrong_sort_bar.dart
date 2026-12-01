// 错题本排序条：最近练习 / 累计错误 + 升降序。
//
// 原先排序入口在 DataTable 表头；改成全宽卡片列表后，表头没了，
// 排序就必须显式摆出来（服务端排序，不是只排当前页）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/pages/records/state/wrong_questions_controller.dart';

class WrongSortBar extends StatelessWidget {
  const WrongSortBar({super.key, required this.controller});

  final WrongQuestionsController controller;

  bool get _byWrong => controller.sortKey == 'wrong';

  void _pickKey(bool byWrong) {
    if (byWrong == _byWrong) return;
    // 换维度默认倒序（最近 / 最多错在前）
    controller.setSort(byWrong ? 1 : 2, false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        ChoiceChip(
          label: const Text('最近练习'),
          selected: !_byWrong,
          onSelected: (_) => _pickKey(false),
        ),
        SizedBox(width: AppMetrics.gapSm.r),
        ChoiceChip(
          label: const Text('累计错误'),
          selected: _byWrong,
          onSelected: (_) => _pickKey(true),
        ),
        const Spacer(),
        TextButton.icon(
          onPressed: () => controller.setSort(
            _byWrong ? 1 : 2,
            !controller.ascending,
          ),
          icon: Icon(
            controller.ascending
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            size: 16.r,
            color: scheme.onSurfaceVariant,
          ),
          label: Text(
            controller.ascending ? '升序' : '降序',
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
