// 错题详情（0151 的 my_wrong_question_detail 返回）。
//
// 与列表行不同：这里带**当时作答的版本**与那份错答，详情页才能把
// 「标准答案」和「我选错的那一项」同时标出来。
//
// ⚠ 服务端的 `wrong_answer` 是**包装对象**（不是作答本身）：
//   { answer, grading, is_correct, self_mastered, answered_at, version_id, version_no }
// 真正的作答 JSON 在 `wrong_answer.answer` 里，形状与 SubmittedAnswer.toJson() 相同。
// 解析时别把整个包装当成作答——那样 answer['type'] 取不到，界面只会显示「已作答」，
// 选项也不会标出当时选错的那一项。

import 'package:mianyang_quiz/entity/practice_session.dart';
import 'package:mianyang_quiz/entity/question_content.dart';

class WrongQuestionDetail {
  const WrongQuestionDetail({
    required this.found,
    required this.available,
    required this.source,
    required this.questionId,
    this.versionId,
    this.versionNo,
    this.qtype,
    this.difficulty,
    this.content,
    this.wrongAnswer,
    this.grading = 'auto',
    this.isCorrect,
    this.selfMastered,
    this.answeredAt,
    this.wrongCount = 0,
    this.currentVersionId,
  });

  final bool found;
  final bool available;

  /// `answered` = 内容是错答当时的版本；`current` = 旧版本已不存在，退回当前版本。
  final String source;

  final String questionId;
  final String? versionId;
  final int? versionNo;
  final String? qtype;
  final int? difficulty;

  /// 题目内容（含 stem/options/answer/analysis）。
  final QuestionContent? content;

  /// 当时的作答 JSON（与 SubmittedAnswer.toJson() 同形）。
  final Map<String, dynamic>? wrongAnswer;

  final String grading;
  final bool? isCorrect;
  final bool? selfMastered;
  final DateTime? answeredAt;
  final int wrongCount;

  /// 当前已发布版本 id；与 versionId 不同时页面提示"该题已更新"。
  final String? currentVersionId;

  factory WrongQuestionDetail.fromJson(Map<String, dynamic> json) {
    final rawContent = json['content'];
    // 0151 的 wrong_answer 是包装：作答本体与判定字段都在里面一层。
    final rawDetail = json['wrong_answer'];
    final wrong = rawDetail is Map ? Map<String, dynamic>.from(rawDetail) : null;
    final rawAnswer = wrong?['answer'];
    final answeredAt = wrong?['answered_at'];
    return WrongQuestionDetail(
      found: json['found'] as bool? ?? false,
      available: json['available'] as bool? ?? false,
      source: json['source'] as String? ?? 'answered',
      questionId: json['question_id'] as String? ?? '',
      versionId: json['version_id'] as String?,
      versionNo: (json['version_no'] as num?)?.toInt(),
      qtype: json['qtype'] as String?,
      difficulty: (json['difficulty'] as num?)?.toInt(),
      content: rawContent is Map
          ? QuestionContent.fromJson(Map<String, dynamic>.from(rawContent))
          : null,
      wrongAnswer: rawAnswer is Map ? Map<String, dynamic>.from(rawAnswer) : null,
      grading: wrong?['grading'] as String? ?? 'auto',
      isCorrect: wrong?['is_correct'] as bool?,
      selfMastered: wrong?['self_mastered'] as bool?,
      answeredAt: answeredAt == null ? null : DateTime.tryParse('$answeredAt'),
      wrongCount: (json['wrong_count'] as num?)?.toInt() ?? 0,
      currentVersionId: json['current_version_id'] as String?,
    );
  }

  /// 构造复盘卡需要的题目快照。
  PracticeItem? get item {
    final content = this.content;
    if (content == null || qtype == null) return null;
    return PracticeItem(
      seq: 0,
      questionId: questionId,
      versionId: versionId ?? '',
      qtype: qtype!,
      difficulty: difficulty,
      content: content,
    );
  }

  /// 构造复盘卡需要的作答记录。
  PracticeAnswerRecord? get record {
    final answer = wrongAnswer;
    if (answer == null) return null;
    return PracticeAnswerRecord(
      questionId: questionId,
      answer: answer,
      grading: grading,
      isCorrect: isCorrect,
      selfMastered: selfMastered,
      answeredAt: answeredAt,
    );
  }

  bool get updated => currentVersionId != null &&
      versionId != null &&
      currentVersionId != versionId;
}
