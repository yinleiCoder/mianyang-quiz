// 考试答题区：大题抬头 + 题号/题型/分值 + 题目本身（可滚动）。
//
// 与练习的答题区有三处刻意的不同：
//   · **选项不乱序**。考试要跟印出来的卷子对得上。
//   · **不揭示任何对错**（reveal 恒为 none）：交卷前谁都不知道判成什么样。
//   · **主观题是手写输入**（shortAnswerMode: essay）。
//
// 2026-11-30 起由 SyncedPageView 承载：本组件只画第 index 题，
// 大题抬头与草稿都按 index 读取，离屏页也正确。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/exam/state/exam_runner.dart';
import 'package:mianyang_quiz/pages/exam/widgets/exam_section_heading.dart';

class ExamQuestionArea extends StatelessWidget {
  const ExamQuestionArea({
    super.key,
    required this.runner,
    required this.index,
    required this.onAnswerChanged,
  });

  final ExamRunner runner;

  /// 本页对应的题目下标。
  final int index;

  final ValueChanged<SubmittedAnswer> onAnswerChanged;

  @override
  Widget build(BuildContext context) {
    final item = runner.itemAt(index);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppMetrics.pagePadding,
        vertical: AppMetrics.gapLg,
      ),
      // 限宽随可用宽度走：手机（可用 < 640）与今天完全一样；宽屏一路放到 1080 为止，
      // 中间不设断点——窗口从 1200 拖到 1600 时题面是连续变宽的，不会有"跳一下"。
      child: LayoutBuilder(
        builder: (context, constraints) => MaxWidthBox(
          maxWidth: constraints.maxWidth
              .clamp(AppMetrics.pageMaxWidth, AppMetrics.pageWideMaxWidth)
              .toDouble(),
          child: Column(
            key: ValueKey('$index-${item.id}'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (runner.startsSection(index)) ...[
                ExamSectionHeading(section: runner.sectionAt(index)),
                SizedBox(height: AppMetrics.gapLg.r),
              ],
              _ItemHeader(number: index + 1, item: item),
              SizedBox(height: AppMetrics.gapMd.r),
              QuestionView(
                qtype: item.qtype,
                content: item.content,
                answer: runner.draftAt(index),
                onAnswerChanged: onAnswerChanged,
                shortAnswerMode: ShortAnswerMode.essay,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 「第 7 题」+ 题型 + 满分。分值必须露出来：它决定了这道题值不值得多花时间。
class _ItemHeader extends StatelessWidget {
  const _ItemHeader({required this.number, required this.item});

  final int number;
  final ExamItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('第 $number 题', style: AppTextStyles.sectionTitle(context)),
        const Spacer(),
        DuoChip(label: item.type.label, tone: DuoChipTone.neutral, dense: true),
        SizedBox(width: AppMetrics.gapXs.r),
        DuoChip(
          label: '${Formatters.score(item.score)} 分',
          tone: DuoChipTone.brand,
          dense: true,
        ),
      ],
    );
  }
}
