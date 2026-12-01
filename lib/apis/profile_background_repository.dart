// 「我的」页背景图写库（0156）。
//
// 单独成类而不是塞进 UserRepository：那个文件早就贴着 200 行红线
// （见 AGENTS.md 的架构检查基线），再加一个写方法只会越滚越大。
// 背景图的读走 Profile.backgroundUrl（user_repository 的列清单），写只走这里。
//
// 与 update_own_profile 分开的 RPC 是刻意的：那条是全量覆盖（漏传即清空），
// 背景必须有自己的入口，见 0156 迁移文件头。

import 'package:mianyang_quiz/utils/utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileBackgroundRepository {
  ProfileBackgroundRepository(this._client);

  final SupabaseClient _client;

  /// 传 null 表示恢复默认封面。服务端只接受自己签名生成的 `backgrounds/…` key。
  Future<void> updateProfileBackground({required String? backgroundUrl}) async {
    try {
      await _client.rpc<void>(
        'update_own_profile_background',
        params: {'p_background_url': backgroundUrl},
      );
    } catch (error) {
      throw mapError(error);
    }
  }
}
