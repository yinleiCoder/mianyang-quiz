// 试卷成绩榜的取数（paper_leaderboard，迁移 0077）。
//
// 为什么单独一个仓储：它与考试作答（PaperRepository 的 start/submit/get）生命周期不同——
// 这是一次纯读的聚合查询，首页/试卷库/成绩单三处都会拉，而作答是有副作用的写路径。
// 混在一起会让"哪些方法会改服务端状态"变得不明显（同 StatsRepository 与 PracticeRepository 的分工）。
//
// 服务端已经决定我能看谁：SECURITY DEFINER 里的 resolve_paper_scope 按调用者身份夹住范围
// （学生只能看自己班/自己学校；教师看班级要过 can_view_class）。客户端只传"我想看哪一档"，
// **不做任何权限判断**——UI 不是安全边界。

import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 榜单口径：与 SQL 的 p_scope 一一对应（0077 建三档、0086 加 province）。
///
/// 注意「全市」0086 起是**真按市筛**（人的市由 profile → school → city 推导，0082），
/// 「全省」才是全平台 —— 在此之前 city 档实际是全平台，两档会给出同一份数字。
/// 键名必须与服务端 resolve_paper_scope 的白名单一字不差，否则服务端直接报"范围不合法"。
enum LeaderboardScopeKey {
  classScope('class', '全班'),
  school('school', '全校'),
  city('city', '全市'),
  province('province', '全省');

  const LeaderboardScopeKey(this.wire, this.label);

  final String wire;
  final String label;
}

class AnalyticsRepository {
  const AnalyticsRepository(this._client);

  final SupabaseClient _client;

  /// 一份卷子的成绩榜。
  ///
  /// [classId] 只在"全班"档且调用者是教师时需要（学生传了也会被服务端夹到自己班）；
  /// 教师班级来自「本校班级」级联选择（0173 起不再按任教专业限制），
  /// 看班级榜没给班级时服务端报 22023——界面应保证选好班再请求，不要替它兜底。
  Future<PaperLeaderboard> fetchLeaderboard({
    required String paperId,
    LeaderboardScopeKey scope = LeaderboardScopeKey.classScope,
    String? classId,
  }) async {
    try {
      final data = await _client.rpc<Map<String, dynamic>>(
        'paper_leaderboard',
        params: {
          'p_paper_id': paperId,
          'p_scope': scope.wire,
          'p_class_id': classId,
        },
      );
      return PaperLeaderboard.fromJson(data);
    } catch (error) {
      throw mapError(error);
    }
  }

  /// 本卷各班的作答人数（paper_class_attempt_counts，0172/0173）。
  ///
  /// 成绩榜/试题分析默认选「本卷有作答的班」时用；服务端只回调用者可见（本校）的班级。
  /// 这是附加信息：失败返回空 Map，不挡榜单与分析的加载。
  Future<Map<String, int>> fetchClassAttemptCounts({
    required String paperId,
  }) async {
    try {
      final data = await _client.rpc<dynamic>(
        'paper_class_attempt_counts',
        params: {'p_paper_id': paperId},
      );
      final out = <String, int>{};
      if (data is List) {
        for (final row in data) {
          if (row is Map && row['class_id'] is String) {
            final n = row['attempts'];
            out[row['class_id'] as String] = n is num ? n.toInt() : 0;
          }
        }
      }
      return out;
    } catch (_) {
      return const {};
    }
  }

  /// 一份卷子的逐题分析（每题正确率、选项分布、错答名单）。
  ///
  /// **门禁比榜单严一档**：学生必须自己已经出分（服务端抛 42501），
  /// 否则选项分布 + 标准答案合起来就是答案本身。页面据此显示"出分后可见"。
  Future<PaperQuestionStats> fetchQuestionStats({
    required String paperId,
    LeaderboardScopeKey scope = LeaderboardScopeKey.classScope,
    String? classId,
  }) async {
    try {
      final data = await _client.rpc<Map<String, dynamic>>(
        'paper_question_stats',
        params: {
          'p_paper_id': paperId,
          'p_scope': scope.wire,
          'p_class_id': classId,
        },
      );
      return PaperQuestionStats.fromJson(data);
    } catch (error) {
      throw mapError(error);
    }
  }

  /// 本人最近 [days] 天的知识点掌握（课程层原始粒度）。
  ///
  /// 上卷到顶层由调用方用 `rollUpByTopNode` 做——服务端只回 node_id 与计数，
  /// 与网页端同一分工（见 lib/utils/node_accuracy.dart 的说明）。
  Future<List<NodeAccuracy>> fetchMyNodeAccuracy({int days = 30}) async {
    try {
      final data = await _client.rpc<Map<String, dynamic>>(
        'my_node_accuracy',
        params: {'p_days': days},
      );
      final rows = data['nodes'];
      if (rows is! List) return const [];
      return rows
          .whereType<Map<String, dynamic>>()
          .map(NodeAccuracy.fromJson)
          .toList(growable: false);
    } catch (error) {
      throw mapError(error);
    }
  }
}
