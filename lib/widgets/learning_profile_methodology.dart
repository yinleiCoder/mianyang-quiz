// 「六项指标怎么算」：学习画像的算法说明（默认折叠）。
//
// 文案必须与 supabase/migrations/0133_student_learning_profile 修订版一致——
// 改口径时先改 SQL，再回来改这里。**不要凭印象写**：
// 之前界面上的「每题至少 5 份已判分作答」就是凭印象写错的。
//
// 折叠而不是常驻：看画像的人先看形状，想追问"这分数哪来的"才展开。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

class _AxisFormula {
  const _AxisFormula(this.label, this.text);

  final String label;
  final String text;
}

const List<_AxisFormula> _formulas = [
  _AxisFormula(
    '掌握力',
    'BKT 逐题掌握度，按「1 + 最少(作答次数, 3)」加权平均；窗口 365 天、最多 600 道题；至少 5 次作答才给分。',
  ),
  _AxisFormula('准确率', '自动判分客观题的答对比例；窗口 90 天；至少 20 次作答才给分。'),
  _AxisFormula(
    '勤奋度',
    '近 28 天有练习或签到的天数（按北京时间切日，同一天只算一次）÷ 20，封顶 100；'
        '90 天内至少 10 次作答才给分。签到只在交卷后的结算弹窗里才会出现，'
        '所以签到日本来就意味着当天做过题。',
  ),
  _AxisFormula(
    '进步力',
    '50 + (近 14 天正确率 − 前 14 天正确率) × 100，钳在 0~100；前 14 天没有作答时记 50；两个 14 天各需至少 10 次作答。',
  ),
  _AxisFormula(
    '知识面',
    '100 × (1 − e^(−不同知识点标签数 / 5))；近 90 天覆盖至少 3 个知识点才给分。',
  ),
  _AxisFormula(
    '稳定性',
    '100 × (1 − 每日正确率的标准差 / 0.35)，钳在 0~100；近 90 天活跃至少 5 天且作答至少 20 次才给分。',
  ),
];

class LearningProfileMethodology extends StatelessWidget {
  const LearningProfileMethodology({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = theme.textTheme.bodySmall;
    final muted = body?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.5,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppMetrics.radiusMedium.r),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: EdgeInsets.symmetric(horizontal: AppMetrics.gapMd.r),
        childrenPadding: EdgeInsets.fromLTRB(
          AppMetrics.gapMd.r,
          0,
          AppMetrics.gapMd.r,
          AppMetrics.gapMd.r,
        ),
        leading: Icon(Icons.help_outline_rounded, size: 18.r),
        title: Text('六项指标怎么算', style: theme.textTheme.labelLarge),
        subtitle: Text('窗口、门槛与公式，都与服务端口径一致', style: muted),
        children: [
          for (final formula in _formulas) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${formula.label}：',
                      style: body?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: formula.text, style: body),
                  ],
                ),
              ),
            ),
            SizedBox(height: AppMetrics.gapSm.r),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '六项都只统计自动判分的客观题（填空/综合等人工判分不计入）；'
              '只描述最近的学习状态，不是能力鉴定。',
              style: muted,
            ),
          ),
        ],
      ),
    );
  }
}
