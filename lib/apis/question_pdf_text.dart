// 标准答案 → 一行可打印文本。从 question_pdf_service.dart 拆出来：
// 单文件行数上限是硬约束（tool/check_architecture.dart）。

import 'package:mianyang_quiz/entity/entity.dart';

/// 标准答案 → 一行可打印文本；没有答案返回 null（不印「答案：」空行）。
String? answerText(ServerAnswer? answer) => switch (answer) {
  null => null,
  ChoiceServerAnswer(:final keys) => keys.isEmpty ? null : keys.join(''),
  TrueFalseServerAnswer(:final value) => value ? '对' : '错',
  BlankServerAnswer(:final values) =>
    values.where((v) => v.trim().isNotEmpty).join(' / ').trim().isEmpty
        ? null
        : values.where((v) => v.trim().isNotEmpty).join(' / '),
  TextServerAnswer(:final samples) => samples.isEmpty ? null : samples.first,
};
