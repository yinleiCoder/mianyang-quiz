// 练习记录列表（PostgREST 直查）。
//
// 单独一个文件，是为了不让 practice_repository.dart 顶到 200 行（架构检查）。
//
// 走 PostgREST 而不是 RPC——服务端没有为"历史列表"提供函数，
// 而 practice_sessions 对本人有 SELECT 策略（RLS 自动限定为本人数据，
// 不必也不该再手工加 user_id 过滤；手工加反而会在将来换策略时出错）。

import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<List<PracticeSessionRecord>> fetchPracticeHistory(
  SupabaseClient client, {
  int limit = 20,
  int offset = 0,
}) async {
  try {
    final rows = await client
        .from('practice_sessions')
        .select(
          'id, source, status, started_at, submitted_at, duration_ms, '
          'total_count, answered_count, correct_count, scored',
        )
        .order('started_at', ascending: false)
        .range(offset, offset + limit - 1);
    return rows.map(PracticeSessionRecord.fromJson).toList();
  } catch (error) {
    throw mapError(error);
  }
}
