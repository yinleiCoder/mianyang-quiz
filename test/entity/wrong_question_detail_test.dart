// 错题详情（0151 my_wrong_question_detail）的解析测试。
//
// 这条回归来自线上症状「你的作答：已作答」：服务端的 wrong_answer 是**包装对象**，
// 作答本体在 wrong_answer.answer 里。把包装当成作答时，answer['type'] 取不到，
// 界面落到兜底文案「已作答」，选项也不会标出学生当时选错的那一项——
// 页面照常渲染，不会报任何错。

import 'package:flutter_test/flutter_test.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/records/widgets/submitted_answer_text.dart';

void main() {
  group('WrongQuestionDetail.fromJson', () {
    test('作答取自 wrong_answer.answer，判定字段取自包装层', () {
      final detail = WrongQuestionDetail.fromJson({
        'found': true,
        'available': true,
        'source': 'answered',
        'question_id': 'q1',
        'version_id': 'v1',
        'version_no': 2,
        'qtype': 'single_choice',
        'difficulty': 2,
        'wrong_answer': {
          'answer': {
            'type': 'choice',
            'keys': ['B'],
          },
          'grading': 'auto',
          'is_correct': false,
          'self_mastered': null,
          'answered_at': '2026-11-29T20:15:00+08:00',
          'version_id': 'v1',
          'version_no': 2,
        },
        'wrong_count': 3,
        'current_version_id': 'v2',
      });

      expect(detail.wrongAnswer, {
        'type': 'choice',
        'keys': ['B'],
      });
      expect(detail.grading, 'auto');
      expect(detail.isCorrect, isFalse);
      expect(detail.answeredAt, isNotNull);
      expect(detail.wrongCount, 3);

      final record = detail.record!;
      expect(record.grading, 'auto');
      expect(record.isCorrect, isFalse);
      // 详情页「你的作答」走的就是这一句：必须是当时选的 B，而不是「已作答」。
      expect(submittedAnswerText(record), 'B');
    });

    test('主观题的自评来自包装层', () {
      final detail = WrongQuestionDetail.fromJson({
        'found': true,
        'source': 'answered',
        'question_id': 'q2',
        'qtype': 'short_answer',
        'wrong_answer': {
          'answer': {'type': 'text'},
          'grading': 'self',
          'is_correct': null,
          'self_mastered': false,
        },
      });

      expect(detail.record!.grading, 'self');
      expect(submittedAnswerText(detail.record), '自评：未掌握');
    });

    test('没有错答记录时 record 为 null', () {
      final detail = WrongQuestionDetail.fromJson({
        'found': true,
        'source': 'current',
        'question_id': 'q3',
      });

      expect(detail.wrongAnswer, isNull);
      expect(detail.record, isNull);
    });
  });
}
