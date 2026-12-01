// 错题本的全宽卡片列表（替代 DataTable）。
//
// 每行由 WrongQuestionTile 画：Row + Expanded 题干，宽度占满可用空间；
// 手机不再需要横向滚动。不可用题保留行、不可点。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/records/widgets/wrong_question_tile.dart';

class WrongQuestionsList extends StatelessWidget {
  const WrongQuestionsList({
    super.key,
    required this.rows,
    required this.onOpen,
    required this.onLoadMore,
    required this.hasMore,
    required this.loadingMore,
  });

  final List<WrongQuestion> rows;
  final ValueChanged<WrongQuestion> onOpen;
  final VoidCallback onLoadMore;
  final bool hasMore;
  final bool loadingMore;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) SizedBox(height: AppMetrics.gapSm.r),
          WrongQuestionTile(
            row: rows[i],
            onTap: rows[i].available ? () => onOpen(rows[i]) : null,
          ),
        ],
        if (hasMore)
          Padding(
            padding: EdgeInsets.only(top: AppMetrics.gapSm.r),
            child: Center(
              child: TextButton.icon(
                onPressed: loadingMore ? null : onLoadMore,
                icon: loadingMore
                    ? SizedBox(
                        width: 16.r,
                        height: 16.r,
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.expand_more_rounded),
                label: Text(loadingMore ? '正在加载…' : '加载更多'),
              ),
            ),
          ),
      ],
    );
  }
}
