// 题目评论（0155）：列表 / 发布 / 删除自己的 / 点赞。
//
// 读走 definer RPC 而不是直接 select：列表要把作者名、头像、点赞数与
// 「我点过没有」一次带回来，用 PostgREST 嵌 profiles + likes 会变成多条查询
// 与 URL 长度问题；一个 RPC 一次往返更简单。
//
// 计数缓存：刷题页的评论按钮按题取一次条数，切题再取。缓存放在仓库实例上
// （全局单例），发布/删除会失效，关闭弹层后按钮再强制重取一次。

import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class QuestionCommentRepository {
  QuestionCommentRepository(this._client);

  final SupabaseClient _client;

  /// 题目 id → 评论数。只用于按钮徽章，不参与任何业务判断。
  final Map<String, int> _counts = {};

  /// 某道题的评论数。默认读缓存；[force] 为 true 时重查。
  Future<int> fetchCount(String questionId, {bool force = false}) async {
    final cached = _counts[questionId];
    if (!force && cached != null) return cached;
    try {
      final data = await _client.rpc(
        'count_question_comments',
        params: {'p_question_id': questionId},
      );
      final count = data is num ? data.toInt() : 0;
      _counts[questionId] = count;
      return count;
    } catch (error) {
      throw mapError(error);
    }
  }

  /// 最新在前的一页评论（默认最多 100 条）。
  ///
  /// RPC 的 `total_count` 是**截断前**的总数，顺手写进缓存——徽章不需要再问一次。
  Future<List<QuestionComment>> fetch(
    String questionId, {
    int limit = 100,
  }) async {
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'list_question_comments',
        params: {'p_question_id': questionId, 'p_limit': limit},
      );
      final comments = rows
          .map(
            (row) => QuestionComment.fromJson(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .toList();
      if (rows.isEmpty) {
        _counts[questionId] = 0;
      } else {
        final total =
            (Map<String, dynamic>.from(rows.first as Map)['total_count'] as num?)
                ?.toInt();
        if (total != null) _counts[questionId] = total;
      }
      return comments;
    } catch (error) {
      throw mapError(error);
    }
  }

  /// 发布一条评论，返回 id。
  Future<String> create({
    required String questionId,
    required String body,
  }) async {
    try {
      final id = await _client.rpc<String>(
        'create_question_comment',
        params: {'p_question_id': questionId, 'p_body': body},
      );
      // 评论数变了：让下一次徽章查询重新取（弹层关闭时按钮会强制刷新）
      _counts.remove(questionId);
      return id;
    } catch (error) {
      throw mapError(error);
    }
  }

  /// 删除自己发的评论。服务端只允许作者本人。
  Future<void> delete(String commentId) async {
    try {
      await _client.rpc<void>(
        'delete_question_comment',
        params: {'p_comment_id': commentId},
      );
      // 不知道是哪道题（弹层里只有评论 id），整体失效即可
      _counts.clear();
    } catch (error) {
      throw mapError(error);
    }
  }

  /// 切换点赞，返回该评论最新点赞数。
  Future<int> toggleLike(String commentId) async {
    try {
      final data = await _client.rpc(
        'toggle_question_comment_like',
        params: {'p_comment_id': commentId},
      );
      return data is num ? data.toInt() : 0;
    } catch (error) {
      throw mapError(error);
    }
  }
}
