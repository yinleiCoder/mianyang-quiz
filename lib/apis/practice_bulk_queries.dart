// 批量交卷（0158）：一次 RPC 提交整卷未提交的作答。
//
// 为什么要单独一个文件：practice_repository.dart 贴着 200 行红线，仓库类只留委托。
//
// 服务端 submit_practice_answers 的差异（与单题 submit_practice_answer）：
//   · 会话级错误（不存在 / 不是你的 / 已结束）照旧 raise；
//   · 单题错误（题目不在会话、主观题未自评……）写进该条结果的 error，不中断整批。
// 所以这里返回成功表 + 失败表，由调用方决定怎么处理。
//
// 返回 null 表示**服务端还没有这个函数**（PGRST202 / 42883）：调用方必须退回逐题串行。

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';

/// 一道待提交的作答。字段与单题 RPC 的参数一一对应。
class PendingPracticeAnswer {
  const PendingPracticeAnswer({
    required this.questionId,
    required this.answer,
    this.durationMs = 0,
    this.selfMastered,
  });

  final String questionId;
  final SubmittedAnswer answer;
  final int durationMs;
  final bool? selfMastered;

  Map<String, dynamic> toJson() => {
    'question_id': questionId,
    'answer': answer.toJson(),
    'duration_ms': durationMs,
    'self_mastered': selfMastered,
  };
}

/// 批量提交的结果：成功题 → 服务端判定；失败题 → 原因（仅用于日志/提示，不参与统计）。
class BulkSubmitOutcome {
  const BulkSubmitOutcome({required this.results, required this.errors});

  final Map<String, SubmitResult> results;
  final Map<String, String> errors;
}

Future<BulkSubmitOutcome?> submitPracticeAnswersBulk(
  SupabaseClient client, {
  required String sessionId,
  required List<PendingPracticeAnswer> answers,
}) async {
  // 没有待提交的题就不必发请求（空数组也会让服务端白跑一次）。
  if (answers.isEmpty) {
    return const BulkSubmitOutcome(results: {}, errors: {});
  }
  try {
    final data = await client.rpc<Map<String, dynamic>>(
      'submit_practice_answers',
      params: {
        'p_session_id': sessionId,
        'p_answers': answers.map((a) => a.toJson()).toList(),
      },
    );
    final rows = data['results'] as List<dynamic>? ?? const [];
    final results = <String, SubmitResult>{};
    final errors = <String, String>{};
    for (final raw in rows) {
      final row = Map<String, dynamic>.from(raw as Map);
      final questionId = row['question_id'] as String?;
      if (questionId == null) continue;
      if (row['ok'] == true) {
        // 行里多出的 question_id / ok 会被 json_serializable 忽略
        results[questionId] = SubmitResult.fromJson(row);
      } else {
        errors[questionId] = '${row['error'] ?? '提交失败'}';
      }
    }
    return BulkSubmitOutcome(results: results, errors: errors);
  } on PostgrestException catch (error) {
    // 未迁移的服务端：函数不在 schema 缓存 / 函数不存在
    if (error.code == 'PGRST202' || error.code == '42883') return null;
    throw mapError(error);
  } catch (error) {
    throw mapError(error);
  }
}
