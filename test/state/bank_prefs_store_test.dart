// 题库分页数偏好：默认 10、1~50 任意整数都能记住、坏数据回落默认。
//
// 为什么值得测：分页数决定每次取多少行数据，读写失败在 Store 里是静默的
// （一个浏览偏好不该挡住题库页）——读错/漏存都不会有人报错，只能靠这里钉住。

import 'package:flutter_test/flutter_test.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('默认每页 10 道（与加设置之前一致）', () {
    expect(BankPrefsStore().pageSize, BankPrefsStore.defaultPageSize);
    expect(BankPrefsStore().pageSize, 10);
  });

  test('按 1 递增的中间值也能改、能持久化', () async {
    final store = BankPrefsStore();
    var notified = 0;
    store.addListener(() => notified++);

    await store.setPageSize(17);
    expect(store.pageSize, 17);
    expect(notified, 1);

    final restored = BankPrefsStore();
    await restored.load();
    expect(restored.pageSize, 17, reason: '改过一次就该记住');
  });

  test('边界 1 与 50 都可设置、可读回', () async {
    for (final size in [
      BankPrefsStore.minPageSize,
      BankPrefsStore.maxPageSize,
    ]) {
      SharedPreferences.setMockInitialValues({});
      final store = BankPrefsStore();
      await store.setPageSize(size);
      expect(store.pageSize, size);

      final restored = BankPrefsStore();
      await restored.load();
      expect(restored.pageSize, size);
    }
  });

  test('同一个值不重复通知；越界值（0 / 51）直接忽略', () async {
    final store = BankPrefsStore();
    var notified = 0;
    store.addListener(() => notified++);

    await store.setPageSize(10);
    await store.setPageSize(0);
    await store.setPageSize(51);
    expect(store.pageSize, 10);
    expect(notified, 0);
  });

  test('本地存了越界的值（降级 / 被工具改坏）回落默认', () async {
    for (final broken in [0, 99]) {
      SharedPreferences.setMockInitialValues({'bank.pageSize': broken});
      final store = BankPrefsStore();
      await store.load();
      expect(store.pageSize, BankPrefsStore.defaultPageSize);
    }
  });
}
