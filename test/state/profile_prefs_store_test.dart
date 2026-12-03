// 「我的」页固定头部偏好：默认关、开过能记住、同一个值不重复通知。
//
// 为什么值得测：这是本机偏好，读写失败在 Store 里是静默的（不该挡住页面），
// 读错/漏存都不会有人报错，只能靠这里钉住。

import 'package:flutter_test/flutter_test.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('默认不固定（保持 SliverAppBar 的折叠行为）', () {
    expect(ProfilePrefsStore().pinHeader, isFalse);
  });

  test('打开后能持久化，下次启动读回来仍是开', () async {
    final store = ProfilePrefsStore();
    var notified = 0;
    store.addListener(() => notified++);

    await store.setPinHeader(true);
    expect(store.pinHeader, isTrue);
    expect(notified, 1);

    final restored = ProfilePrefsStore();
    await restored.load();
    expect(restored.pinHeader, isTrue, reason: '改过一次就该记住');
  });

  test('关掉同样能记住；同一个值不重复通知', () async {
    final store = ProfilePrefsStore(true);
    var notified = 0;
    store.addListener(() => notified++);

    await store.setPinHeader(true);
    expect(notified, 0);

    await store.setPinHeader(false);
    expect(store.pinHeader, isFalse);
    expect(notified, 1);

    final restored = ProfilePrefsStore();
    await restored.load();
    expect(restored.pinHeader, isFalse);
  });
}
