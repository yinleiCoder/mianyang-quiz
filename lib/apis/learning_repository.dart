// 学习画像与 AI 学习路径的取数
// （student_learning_profile / classmate_learning_profile、my_bkt_profile /
//  my_recommended_practice，0122/0128/0154）。
//
// 与其它仓储一样：只负责调 RPC / 查表、解析实体、把异常转成 AppException；
// 权限与算法都在服务端（只读数据，不返回题干/答案）。
// 同学名册放在这里而不是 UserRepository：它只服务于学习画像对比，
// 而且 UserRepository 已经贴着 200 行上限。
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';

class LearningRepository {
  LearningRepository(this._client);

  final SupabaseClient _client;

  // 画像 / 洞察都是纯只读的 BKT 计算（单次 0.4–2s），同一账号在 TTL 内重复打开
  // 页面直接复用；同 key 的并发请求也会合并。登出时 clearCaches() 清空，
  // 别让下一个账号看到上一份。
  final _bktProfiles = _KeyedCache<BktProfile>(const Duration(minutes: 8));
  final _insights = _KeyedCache<LearningInsight>(const Duration(minutes: 8));
  final _profiles = _KeyedCache<LearningProfile>(const Duration(minutes: 8));
  final _classmates = _KeyedCache<List<Classmate>>(const Duration(minutes: 5));

  /// 登出 / 换账号时调用（见 session_scoped_reset.dart）。
  void clearCaches() {
    _bktProfiles.clear();
    _insights.clear();
    _profiles.clear();
    _classmates.clear();
  }

  /// 我的掌握度画像。失败抛 AppException（页面用 mapError 显示中文提示）。
  Future<BktProfile> fetchProfile({int days = 365, int maxItems = 600}) =>
      _bktProfiles.fetch('$days|$maxItems', () async {
        try {
          final data = await _client.rpc<Map<String, dynamic>>(
            'my_bkt_profile',
            params: {'p_days': days, 'p_max_items': maxItems},
          );
          return BktProfile.fromJson(data);
        } catch (error) {
          throw mapError(error);
        }
      });

  /// 学情洞察（0152）：按科目子树 / 知识点算 BKT 掌握度与正确题数。
  /// 题目总数是子树口径（0075：题目可挂任意层级），这是本页"题目数"的权威来源。
  Future<LearningInsight> fetchInsight({
    String? nodeId,
    String? tagId,
    int days = 365,
  }) => _insights.fetch('${nodeId ?? ''}|${tagId ?? ''}|$days', () async {
    try {
      final data = await _client.rpc<Map<String, dynamic>>(
        'my_bkt_insight',
        params: {
          'p_node_id': nodeId,
          'p_tag_id': tagId,
          'p_days': days,
          // 掌上端不需要逐周掌握度（网页端才画趋势线）
          'p_include_mastery_trend': false,
        },
      );
      return LearningInsight.fromJson(Map<String, dynamic>.from(data));
    } catch (error) {
      throw mapError(error);
    }
  });

  /// 我的学习画像（0128）。只回六轴与计数，persona/summary 在客户端拼装。
  ///
  /// [studentId] 为空 = 自己（`student_learning_profile`）；
  /// 非空 = 同班同学（`classmate_learning_profile`，0154），返回体完全一致。
  /// 权限在服务端：同学只能读同一个班（class_id 相同且非空）的人。
  Future<LearningProfile> fetchLearningProfile({
    int days = 90,
    String? studentId,
  }) => _profiles.fetch('${studentId ?? 'self'}|$days', () async {
    try {
      final data = studentId == null
          ? await _client.rpc<Map<String, dynamic>>(
              'student_learning_profile',
              params: {'p_student_id': null, 'p_days': days},
            )
          : await _client.rpc<Map<String, dynamic>>(
              'classmate_learning_profile',
              params: {'p_student_id': studentId, 'p_days': days},
            );
      return LearningProfile.fromJson(data);
    } catch (error) {
      throw mapError(error);
    }
  });

  /// 同班同学名册（学习画像对比用，0154）。
  ///
  /// 只取 id 与姓名：六轴画像要按人调用 `classmate_learning_profile` 逐人取，
  /// 这里不带任何作答数据。**排除自己由调用方做**——本方法不知道「我是谁」。
  /// `profiles` 的 RLS 是 select_any_auth，学生之间读得到姓名与班级。
  Future<List<Classmate>> fetchClassmates(String classId) =>
      _classmates.fetch(classId, () async {
        try {
          final rows = await _client
              .from('profiles')
              .select('user_id, name')
              .eq('class_id', classId)
              .eq('identity', 'student')
              .order('name');
          return rows
              .map(Classmate.fromJson)
              .where((mate) => mate.userId.isNotEmpty)
              .toList();
        } catch (error) {
          throw mapError(error);
        }
      });

  /// AI 推荐练习。[mode] 与服务端白名单一致：balanced / weak / review / challenge。
  Future<LearningPlan> fetchRecommendedPractice({
    int limit = 20,
    String? nodeId,
    String mode = 'balanced',
  }) async {
    try {
      final data = await _client.rpc<Map<String, dynamic>>(
        'my_recommended_practice',
        params: {'p_limit': limit, 'p_node_id': nodeId, 'p_mode': mode},
      );
      return LearningPlan.fromJson(data);
    } catch (error) {
      throw mapError(error);
    }
  }
}

/// 带 key 的 TTL 缓存 + 同 key 并发合并。
///
/// 为什么不用 utils 的 `TtlCache<T>`：那个只存一份值，而这里要按
/// 「学生 id / 筛选条件 / 天数」分别缓存。只缓存成功结果；失败不写，下一次照常重试。
class _KeyedCache<T> {
  _KeyedCache(this.maxAge);

  final Duration maxAge;
  final Map<String, T> _values = {};
  final Map<String, DateTime> _at = {};
  final Map<String, Future<T>> _inflight = {};

  /// 清空次数。登录用户换人时 clear() 会 +1，晚到的旧请求据此不再写缓存。
  int _generation = 0;

  Future<T> fetch(String key, Future<T> Function() load) {
    final at = _at[key];
    if (at != null && _values.containsKey(key)) {
      if (DateTime.now().difference(at) < maxAge) {
        return Future.value(_values[key] as T);
      }
    }
    final pending = _inflight[key];
    if (pending != null) return pending;
    final generation = _generation;
    final future = load()
        .then((result) {
          // 登出/换账号（clear）之后才回来的旧请求不能写进缓存：
          // 缓存 key 是 'self|90' 这种账号无关的值，写进来会让下一个账号
          // 在 8 分钟内直接读到上一个人的画像。
          if (generation == _generation) {
            _values[key] = result;
            _at[key] = DateTime.now();
          }
          return result;
        })
        // ⚠ 回调必须是**块体**，不能写成 `=> _inflight.remove(key)`：
        // remove 返回的是被移除的那个 Future（就是 future 自己），
        // 而 whenComplete 会**等回调返回的 Future 完成**才让 future 完成 ——
        // 自己等自己，future 永远不会结束。表现是 RPC 已经 200、缓存也写进去了，
        // 调用方却一直停在加载态（2026-12-02 首页学习画像"一直在加载"的根因）。
        .whenComplete(() {
          _inflight.remove(key);
        });
    _inflight[key] = future;
    return future;
  }

  void clear() {
    _generation++;
    _values.clear();
    _at.clear();
    _inflight.clear();
  }
}
