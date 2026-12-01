// 学情洞察薄弱知识点：按掌握度升序（服务端已排好），样本不足明确标出。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class InsightTagList extends StatelessWidget {
  const InsightTagList({super.key, required this.tags});

  final List<InsightTag> tags;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rows = tags.take(10).toList();

    return DuoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '薄弱知识点',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: AppMetrics.gapXs.r),
          if (rows.isEmpty)
            Text(
              '还没有足够的知识点样本。多练几组，这里会按掌握度从低到高列出短板。',
              style: AppTextStyles.caption(context).copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            for (final tag in rows)
              Padding(
                padding: EdgeInsets.only(top: AppMetrics.gapSm.r),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tag.tagName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    if (tag.insufficient)
                      Padding(
                        padding: EdgeInsets.only(right: AppMetrics.gapXs.r),
                        child: const DuoChip(
                          label: '样本不足',
                          tone: DuoChipTone.neutral,
                          dense: true,
                        ),
                      ),
                    Text(
                      '${masteryPercent(tag.mastery)} · ${tag.attempts} 次',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
