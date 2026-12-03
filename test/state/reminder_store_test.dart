// 学习提醒：时间计算、权限拒绝、持久化与重新排期（2026-12-02）。
//
// 为什么值得测：跨天判断（今天的时间已过 → 明天）最容易写反；权限拒绝若没回滚，
// 界面会显示“已开启”但系统永远不会弹通知——两种都不会让 analyze 报错。

import 'package:flutter_test/flutter_test.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('今天的时间还没到 → 就是今天', () {
    final now = tz.TZDateTime(tz.local, 2026, 12, 2, 20, 0);
    final next = nextReminderInstant(now, 21, 0);
    expect(next.day, 2);
    expect(next.hour, 21);
    expect(next.minute, 0);
  });

  test('今天的时间已过 → 顺延到明天', () {
    final now = tz.TZDateTime(tz.local, 2026, 12, 2, 21, 0);
    final next = nextReminderInstant(now, 21, 0);
    expect(next.day, 3, reason: '正好等于 now 也要顺延，否则会立刻触发一次');
    expect(next.hour, 21);
  });

  test('默认关闭、21:00', () {
    final store = ReminderStore(_FakeNotifications(), supported: true);
    expect(store.enabled, isFalse);
    expect(store.hour, 21);
    expect(store.minute, 0);
  });

  test('load 读取偏好；开启时重新排期', () async {
    SharedPreferences.setMockInitialValues({
      'reminder.enabled': true,
      'reminder.hour': 8,
      'reminder.minute': 30,
    });
    final fake = _FakeNotifications();
    final store = ReminderStore(fake, supported: true);

    await store.load();

    expect(store.ready, isTrue);
    expect(store.enabled, isTrue);
    expect(store.hour, 8);
    expect(store.minute, 30);
    expect(fake.scheduled, [(8, 30)]);
  });

  test('权限被拒：保持关闭并标记，不能假装开启', () async {
    final fake = _FakeNotifications(grant: false);
    final store = ReminderStore(fake, supported: true);

    final ok = await store.setEnabled(true);

    expect(ok, isFalse);
    expect(store.enabled, isFalse);
    expect(store.permissionDenied, isTrue);
    expect(fake.scheduled, isEmpty);
  });

  test('开启后改时间会重排，并持久化给下次启动', () async {
    final fake = _FakeNotifications();
    final store = ReminderStore(fake, supported: true);

    await store.setEnabled(true);
    await store.setTime(hour: 7, minute: 15);

    expect(fake.scheduled.last, (7, 15));

    final restored = ReminderStore(_FakeNotifications(), supported: true);
    await restored.load();
    expect(restored.enabled, isTrue);
    expect(restored.hour, 7);
    expect(restored.minute, 15);
  });

  test('关闭会取消已排期的提醒', () async {
    final fake = _FakeNotifications();
    final store = ReminderStore(fake, supported: true);

    await store.setEnabled(true);
    await store.setEnabled(false);

    expect(store.enabled, isFalse);
    expect(fake.cancels, 1);
  });

  test('不支持的平台不申请权限、不排期', () async {
    final fake = _FakeNotifications();
    final store = ReminderStore(fake, supported: false);

    final ok = await store.setEnabled(true);

    expect(ok, isFalse);
    expect(store.enabled, isFalse);
    expect(fake.scheduled, isEmpty);
    expect(fake.permissionRequests, 0);
  });

  group('固定偏移时区（2026-12-03 真机故障）', () {
    test('parseFixedOffset 认得系统常见的固定偏移写法', () {
      expect(parseFixedOffset('GMT+08:00'), const Duration(hours: 8));
      expect(
        parseFixedOffset('UTC-05:30'),
        const Duration(hours: -5, minutes: -30),
      );
      expect(parseFixedOffset('GMT+8'), const Duration(hours: 8));
      expect(parseFixedOffset('+08:00'), const Duration(hours: 8));
      expect(parseFixedOffset('Asia/Shanghai'), isNull);
      expect(parseFixedOffset('GMT+15:00'), isNull, reason: '现实偏移最大 ±14 小时');
    });

    test('GMT+08:00 能解析出正确偏移，不再抛 LocationNotFound', () {
      final location = resolveLocalLocation('GMT+08:00');
      final now = tz.TZDateTime(location, 2026, 12, 3, 21, 0);
      expect(now.hour, 21);
      expect(now.timeZoneOffset, const Duration(hours: 8));
      expect(now.toUtc().hour, 13, reason: '21:00 +08:00 = 13:00 UTC');
    });

    test('固定偏移下每日提醒仍按本机时间顺延', () {
      final location = resolveLocalLocation('GMT+08:00');
      final now = tz.TZDateTime(location, 2026, 12, 2, 21, 0);
      final next = nextReminderInstant(now, 21, 0);
      expect(next.day, 3);
      expect(next.hour, 21);
    });

    test('IANA 名字保持原样', () {
      expect(resolveLocalLocation('Asia/Shanghai').name, 'Asia/Shanghai');
    });

    test('无法识别的 ID 兜底为东八区固定偏移', () {
      final location = resolveLocalLocation('Vendor/Custom_Zone');
      final now = tz.TZDateTime(location, 2026, 12, 3, 21, 0);
      expect(now.timeZoneOffset, const Duration(hours: 8));
    });
  });

  test('测试提醒：权限被关时同步置 permissionDenied', () async {
    final fake = _FakeNotifications(
      testResult: TestReminderResult.permissionDenied,
    );
    final store = ReminderStore(fake, supported: true);

    final result = await store.sendTest();

    expect(result, TestReminderResult.permissionDenied);
    expect(store.permissionDenied, isTrue);
  });
}

class _FakeNotifications extends NotificationService {
  _FakeNotifications({
    this.grant = true,
    this.testResult = TestReminderResult.sent,
  });

  final bool grant;
  final TestReminderResult testResult;
  final List<(int, int)> scheduled = [];
  int cancels = 0;
  int permissionRequests = 0;

  @override
  bool get supported => true;

  @override
  Future<bool> initialize() async => true;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return grant;
  }

  @override
  Future<void> scheduleDaily({required int hour, required int minute}) async {
    scheduled.add((hour, minute));
  }

  @override
  Future<void> cancelDaily() async {
    cancels++;
  }

  @override
  Future<TestReminderResult> showTest() async => testResult;
}
