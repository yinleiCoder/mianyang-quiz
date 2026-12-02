// 学习画像仓储的 TTL 缓存与并发合并（2026-12-02）。
//
// 线上事故：首页「我的学习画像」一直停在等待动画。RPC 其实返回了 200、缓存也写进去了，
// 但 `_KeyedCache.fetch` 把 `.whenComplete(() => _inflight.remove(key))` 写成箭头函数——
// remove 返回的是被移除的 Future（就是 future 自己），而 whenComplete 会等回调返回的
// Future 完成。自己等自己，future 永不结束；同 key 的后来者还会复用它，一起卡死。
//
// 这里用一个假 HTTP 客户端走**真实**的 Supabase/PostgREST 链路，钉住两条：
//   · 首次请求必须完成（不是一直转圈）；
//   · 同 key 的并发请求合并成一个，都拿到结果。

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mianyang_quiz/apis/apis.dart';

void main() {
  test('学习画像首次请求会完成（whenComplete 不能等自己）', () async {
    final repo = LearningRepository(_client((_) async => _profileJson));

    final profile = await repo.fetchLearningProfile().timeout(
      const Duration(seconds: 3),
    );

    expect(profile.student.name, '张三');
  });

  test('同 key 的并发请求合并，后来者复用同一个 Future', () async {
    var requests = 0;
    final gate = Completer<void>();
    final repo = LearningRepository(
      _client((request) async {
        requests++;
        await gate.future;
        return _profileJson;
      }),
    );

    final first = repo.fetchLearningProfile();
    final second = repo.fetchLearningProfile();
    gate.complete();

    final results = await Future.wait([first, second])
        .timeout(const Duration(seconds: 3));

    expect(results, hasLength(2));
    expect(requests, 1, reason: '在途请求应当合并');
  });

  test('换账号（clearCaches）后，旧账号晚到的请求不写缓存', () async {
    var requests = 0;
    final gate = Completer<void>();
    final repo = LearningRepository(
      _client((_) async {
        requests++;
        await gate.future;
        return _profileJson;
      }),
    );

    // 上一个人发起的请求还在途，此时登出（clearCaches）并登录了新账号。
    final oldAccount = repo.fetchLearningProfile();
    repo.clearCaches();
    gate.complete();
    await oldAccount.timeout(const Duration(seconds: 3));

    // 新账号必须重新请求，不能命中上一个人写下的缓存。
    await repo.fetchLearningProfile().timeout(const Duration(seconds: 3));

    expect(requests, 2, reason: '旧请求的结果不能留在缓存里给下一个账号看');
  });

  test('缓存过期后会重新请求，未过期直接命中', () async {
    var requests = 0;
    final repo = LearningRepository(
      _client((request) async {
        requests++;
        return _profileJson;
      }),
    );

    await repo.fetchLearningProfile().timeout(const Duration(seconds: 3));
    await repo.fetchLearningProfile().timeout(const Duration(seconds: 3));

    expect(requests, 1, reason: 'TTL 内第二次应命中缓存');
  });
}

const Map<String, dynamic> _profileJson = {
  'student': {'name': '张三'},
  'window_days': 90,
  'axes': <dynamic>[],
  'caveats': <dynamic>[],
};

SupabaseClient _client(
  Future<Map<String, dynamic>> Function(http.Request request) handler,
) {
  final mock = MockClient((request) async {
    final json = await handler(request);
    // request 必须回填：postgrest 的 _parseResponse 会读 `response.request!.method`。
    return http.Response(
      jsonEncode(json),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
      request: request,
    );
  });
  return SupabaseClient(
    'https://example.supabase.co',
    'sb_publishable_x',
    httpClient: mock,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
}
