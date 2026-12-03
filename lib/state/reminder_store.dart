// 学习提醒偏好：开关 + 每天提醒时间。跨页 ChangeNotifier + 本地持久化。
//
// 与 ThemeStore 同一套口径：读不到 / 写不下一律静默——偏好坏了最多表现为
// “下次启动忘了”，不该弹错误、更不该挡住启动。
//
// 排期本身归 NotificationService（平台细节在那边）；本类只在状态变化时下达
// 「排期 / 取消」指令，并保证单测可以注入 fake 而不碰真实插件。

import 'package:flutter/foundation.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReminderStore extends ChangeNotifier {
  ReminderStore(this._notifications, {bool? supported})
    : _supported = supported ?? _notifications.supported;

  final NotificationService _notifications;

  /// 默认跟随 NotificationService（Android 为 true）；测试可注入覆盖。
  final bool _supported;

  static const _enabledKey = 'reminder.enabled';
  static const _hourKey = 'reminder.hour';
  static const _minuteKey = 'reminder.minute';

  bool _enabled = false;
  int _hour = 21;
  int _minute = 0;
  bool _ready = false;
  bool _permissionDenied = false;

  bool get enabled => _enabled;
  bool get supported => _supported;

  /// 本地偏好是否已读完（页面在 false 时显示加载态）。
  bool get ready => _ready;

  int get hour => _hour;
  int get minute => _minute;

  /// 用户拒绝过通知权限（页面据此给指引）。
  bool get permissionDenied => _permissionDenied;

  /// 启动时读一次并重新排期（覆盖时区变化后的旧计划）。
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_enabledKey) ?? false;
      _hour = (prefs.getInt(_hourKey) ?? 21).clamp(0, 23);
      _minute = (prefs.getInt(_minuteKey) ?? 0).clamp(0, 59);
      if (_enabled && _supported) {
        await _notifications.initialize();
        await _notifications.scheduleDaily(hour: _hour, minute: _minute);
      }
    } catch (_) {
      // 见文件头：静默
    } finally {
      _ready = true;
      notifyListeners();
    }
  }

  /// 打开时申请通知权限；被拒则保持关闭并返回 false。
  Future<bool> setEnabled(bool value) async {
    if (!_supported) return false;
    if (value) {
      final granted = await _notifications.requestPermission();
      if (!granted) {
        _permissionDenied = true;
        notifyListeners();
        return false;
      }
      _permissionDenied = false;
    }

    _enabled = value;
    notifyListeners();
    await _writeBool(_enabledKey, value);

    try {
      if (value) {
        await _notifications.scheduleDaily(hour: _hour, minute: _minute);
      } else {
        await _notifications.cancelDaily();
      }
    } catch (_) {
      // 排期失败先留着开关值：下次启动 load() 会再排一次
    }
    return true;
  }

  Future<void> setTime({required int hour, required int minute}) async {
    final h = hour.clamp(0, 23);
    final m = minute.clamp(0, 59);
    if (h == _hour && m == _minute) return;

    _hour = h;
    _minute = m;
    notifyListeners();
    await _writeInt(_hourKey, h);
    await _writeInt(_minuteKey, m);

    if (_enabled && _supported) {
      try {
        await _notifications.scheduleDaily(hour: h, minute: m);
      } catch (_) {
        // 同 setEnabled：静默，下次启动重试
      }
    }
  }

  /// 发测试提醒。权限/渠道被关时同步置 [permissionDenied]，
  /// 让页面上的指引卡也跟着出现。
  Future<TestReminderResult> sendTest() async {
    final result = await _notifications.showTest();
    if (result == TestReminderResult.permissionDenied ||
        result == TestReminderResult.channelDisabled) {
      _permissionDenied = true;
      notifyListeners();
    } else if (result == TestReminderResult.sent) {
      _permissionDenied = false;
      notifyListeners();
    }
    return result;
  }

  Future<void> _writeBool(String key, bool value) async {
    try {
      await (await SharedPreferences.getInstance()).setBool(key, value);
    } catch (_) {
      // 见文件头：静默
    }
  }

  Future<void> _writeInt(String key, int value) async {
    try {
      await (await SharedPreferences.getInstance()).setInt(key, value);
    } catch (_) {
      // 见文件头：静默
    }
  }
}
