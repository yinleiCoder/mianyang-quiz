// 学校名单的读取 + 进程内 TTL 缓存。
//
// 学校是全市共享、变化极慢的参考数据；个人资料页、注册/改校选择器都会拉全表。
// 原来每打开一次就多一跳（0.4–1.5s），现在 10 分钟内复用。
//
// 单独一个文件：user_repository.dart 贴着 200 行红线，仓储只留一行委托。
// 缓存是全局的（与调用者身份无关），登出不需要清。

import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _schoolsTtl = Duration(minutes: 10);
final _activeSchools = TtlCache<List<School>>(_schoolsTtl);
final _allSchools = TtlCache<List<School>>(_schoolsTtl);

Future<List<School>> fetchSchoolsCached(
  SupabaseClient client, {
  bool onlyActive = true,
}) async {
  final cache = onlyActive ? _activeSchools : _allSchools;
  final cached = cache.read();
  if (cached != null) return cached;
  try {
    var query = client.from('schools').select('id, name, is_active');
    if (onlyActive) query = query.eq('is_active', true);
    final rows = await query.order('name');
    final schools = rows.map(School.fromJson).toList();
    cache.write(schools);
    return schools;
  } catch (error) {
    throw mapError(error);
  }
}
