// 本机通知（学习提醒）的唯一入口。
//
// 只做两件事：初始化插件、排期/取消/测试通知。开关与时间归 ReminderStore。
//
// 2026-12-02 平台口径：只在 Android 生效。Windows 实现虽然支持 zonedSchedule，
// 但**不会按 matchDateTimeComponents 每天重复**（插件文档明写只会发下一次），
// 且非 MSIX 包名下 cancel 无效——放出来就是"关了还在提醒"，所以直接闸掉。
//
// 不引入 android_alarm_manager_plus：zonedSchedule 已经走系统 AlarmManager，
// 不需要后台 Dart isolate。也不引入 permission_handler：通知权限用插件自带 API。

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

// 同目录走精确路径（见 apis.dart 文件头的约定）
import 'reminder_timezone.dart';

/// 「发送测试提醒」的结果：页面据此说清是权限、渠道还是插件失败，
/// 而不是一律弹「已发送，没看到请检查权限」。
enum TestReminderResult {
  sent,
  unsupported,
  permissionDenied,
  channelDisabled,
  failed,
}

class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  /// 每日提醒与测试通知的固定 id（取消/覆盖都按它）。
  static const int dailyReminderId = 1001;
  static const int testReminderId = 1002;

  static const String channelId = 'study_reminder';
  static const String channelName = '学习提醒';

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: '每天固定时间提醒学习',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  /// 当前平台是否支持学习提醒（见文件头）。
  bool get supported => Platform.isAndroid;

  /// 初始化时区与插件。可重复调用；失败会让调用方静默降级。
  Future<bool> initialize() async {
    if (!supported) return false;
    if (_initialized) return true;
    tzdata.initializeTimeZones();
    final info = await FlutterTimezone.getLocalTimezone();
    // 不能直接 tz.getLocation：系统时区可能不是 IANA 名字，见 resolveLocalLocation
    tz.setLocalLocation(resolveLocalLocation(info.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        // 专用纯白剪影；不要用 @mipmap/ic_launcher（自适应图标在部分 OEM 上当
        // 通知小图标会不显示或只剩一个白方块）
        android: AndroidInitializationSettings('ic_stat_study'),
      ),
    );
    _initialized = true;
    return true;
  }

  /// Android 13+ 的运行时通知权限；旧系统或拿不到实现时按“已允许”处理。
  Future<bool> requestPermission() async {
    if (!supported) return false;
    await initialize();
    final result = await _android?.requestNotificationsPermission();
    return result ?? true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// 每天 [hour]:[minute] 重复；今天已过则从明天开始。
  ///
  /// 优先精确闹钟；Android 12+ 未授权精确闹钟时退到 inexact（仍每天提醒，
  /// 只是可能被系统挪后几分钟）。
  Future<void> scheduleDaily({required int hour, required int minute}) async {
    if (!await initialize()) return;
    final next = nextReminderInstant(tz.TZDateTime.now(tz.local), hour, minute);
    try {
      await _zonedSchedule(next, AndroidScheduleMode.exactAllowWhileIdle);
    } on PlatformException {
      await _zonedSchedule(next, AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  Future<void> _zonedSchedule(tz.TZDateTime next, AndroidScheduleMode mode) {
    return _plugin.zonedSchedule(
      id: dailyReminderId,
      title: '该学习啦',
      body: '花 10 分钟完成今天的练习吧',
      scheduledDate: next,
      notificationDetails: _details,
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelDaily() async {
    if (!supported) return;
    await initialize();
    await _plugin.cancel(id: dailyReminderId);
  }

  /// 发一条测试通知，并把"为什么没发出去"说清楚。
  ///
  /// 2026-12-03 真机反馈：页面先弹了「已发送」，但用户根本没收到——原来这里既
  /// 没申请 Android 13+ 的运行时权限，也不看应用级开关/渠道状态，`show()` 在没有
  /// 权限时会静默失败。现在先申请权限、再查开关与「学习提醒」渠道，结果交给页面。
  Future<TestReminderResult> showTest() async {
    if (!supported) return TestReminderResult.unsupported;
    try {
      if (!await initialize()) return TestReminderResult.unsupported;
      final android = _android;
      // null = 旧系统没有这个运行时权限；false = 用户/系统关了
      final granted = await android?.requestNotificationsPermission();
      final enabled = await android?.areNotificationsEnabled();
      if (granted == false || enabled == false) {
        return TestReminderResult.permissionDenied;
      }
      // 应用级开关开着，但用户可能单独把「学习提醒」这个渠道关成「关闭」
      final channels = await android?.getNotificationChannels();
      if (channels != null) {
        for (final channel in channels) {
          if (channel.id == channelId &&
              channel.importance == Importance.none) {
            return TestReminderResult.channelDisabled;
          }
        }
      }
      await _plugin.show(
        id: testReminderId,
        title: '学习提醒',
        body: '测试通知：提醒时间设置成功。',
        notificationDetails: _details,
      );
      return TestReminderResult.sent;
    } catch (e, st) {
      // 插件/通道异常：页面提示"发送失败"，不再谎报成功。
      // 异常必须打出来——页面只有一句"发送失败"，吞掉后现场无从排查
      // （2026-12-03 就是靠这条日志定位到 release 包缺 drawable 的 invalid_icon）。
      debugPrint('NotificationService.showTest failed: $e\n$st');
      return TestReminderResult.failed;
    }
  }
}

/// 下一个「每天 hour:minute」的时刻；今天已过就顺延到明天。
///
/// 单独提成顶层函数：排期与单测共用同一份口径（跨天判断最容易写反）。
tz.TZDateTime nextReminderInstant(tz.TZDateTime now, int hour, int minute) {
  var next = tz.TZDateTime(
    tz.local,
    now.year,
    now.month,
    now.day,
    hour,
    minute,
  );
  if (!next.isAfter(now)) {
    next = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day + 1,
      hour,
      minute,
    );
  }
  return next;
}
