// 刷题页的「报告」按钮：把题目问题发给本题作者。
//
// 按钮名从「这题有问题」改成「报告」（2026-12-01 用户口径），并从题目正文下方
// 移到收藏按钮右侧的底部操作条里。提交仍走 QuestionReportRepository。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:provider/provider.dart';
import 'package:mianyang_quiz/pages/practice/widgets/practice_icon_action.dart';

class PracticeReportButton extends StatelessWidget {
  const PracticeReportButton({
    super.key,
    required this.questionId,
    required this.versionId,
    this.color,
  });

  final String questionId;
  final String versionId;
  final Color? color;

  Future<void> _open(BuildContext context) {
    return showQuestionReportSheet(
      context,
      questionId: questionId,
      versionId: versionId,
      // 练习快照里没有 version_no；弹层对 null 有兜底文案
      versionNo: null,
      onSubmit: (category, content) =>
          context.read<QuestionReportRepository>().submit(
            questionId: questionId,
            versionId: versionId,
            category: category.wire,
            content: content,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PracticeIconAction(
      icon: Icons.flag_outlined,
      tooltip: '报告',
      color: color,
      onPressed: () => _open(context),
    );
  }
}
