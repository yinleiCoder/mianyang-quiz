// 课堂倒计时的纯逻辑：不碰 UI、不碰插件，可脱离 Flutter 组件测试。
// 计时基准是**截止时刻**（每次 tick 重算 deadline - now）：后台/掉帧时定时器会被
// 节流，逐次递减会越走越慢。显示取整用 ceil（剩 4:59.9 显示 05:00），
// `onFinished` 只回调一次——重复的 tick / pause / refresh 都不会再响。

import 'dart:async';

import 'package:flutter/foundation.dart';

enum CountdownStatus { idle, running, paused, finished }

class CountdownController extends ChangeNotifier {
  CountdownController({
    DateTime Function()? clock,
    this.onFinished,
    Duration initial = const Duration(minutes: 5),
  }) : _clock = clock ?? DateTime.now,
       _total = initial,
       _remaining = initial;

  /// 预设时长（分钟）。自定义可以到 [minDuration] ~ [maxDuration]。
  static const List<Duration> presets = [
    Duration(minutes: 1),
    Duration(minutes: 3),
    Duration(minutes: 5),
    Duration(minutes: 10),
    Duration(minutes: 15),
    Duration(minutes: 30),
  ];

  static const Duration minDuration = Duration(seconds: 1);
  static const Duration maxDuration = Duration(minutes: 99, seconds: 59);

  /// 测试注入用；生产走 [DateTime.now]。
  final DateTime Function() _clock;

  /// 到点只回调一次（页面据此响铃/震动）。
  final VoidCallback? onFinished;

  Timer? _ticker;
  CountdownStatus _status = CountdownStatus.idle;
  Duration _total;
  Duration _remaining;
  DateTime? _deadline;
  bool _finishNotified = false;
  int _lastShownSecond = -1;

  CountdownStatus get status => _status;
  bool get isRunning => _status == CountdownStatus.running;
  Duration get total => _total;
  Duration get remaining => _remaining;

  /// 预设/自定义只在未开始或已结束时可选；暂停中改时长会把剩时丢掉，不允许。
  bool get canSelect =>
      _status == CountdownStatus.idle || _status == CountdownStatus.finished;

  /// 剩余时间（向上取整到秒），直接给 `Formatters.clock` 显示。
  Duration get displayRemaining {
    if (_remaining <= Duration.zero) return Duration.zero;
    final ms = _remaining.inMilliseconds;
    return Duration(seconds: (ms + 999) ~/ 1000);
  }

  /// 0..1；进度环用。总时长为 0 时按 0 处理。
  double get progress {
    if (_total <= Duration.zero) return 0;
    final value = _remaining.inMilliseconds / _total.inMilliseconds;
    return value.clamp(0.0, 1.0);
  }

  /// 最后 10 秒（且还在跑）：数字变红，并按整秒奇偶闪烁。
  bool get isLow =>
      _status == CountdownStatus.running &&
      _remaining > Duration.zero &&
      displayRemaining <= const Duration(seconds: 10);

  /// 选择时长。运行中/暂停中忽略（返回 false 便于界面提示）。
  bool select(Duration duration) {
    if (!canSelect) return false;
    final clamped = _clamp(duration);
    _total = clamped;
    _remaining = clamped;
    _status = CountdownStatus.idle;
    _deadline = null;
    _finishNotified = false;
    _lastShownSecond = -1;
    notifyListeners();
    return true;
  }

  /// 开始（idle）或继续（paused）。已结束时从整段时长重来。
  void start() {
    if (_status == CountdownStatus.running) return;
    if (_status == CountdownStatus.finished) {
      restart();
      return;
    }
    _begin();
  }

  /// 从整段时长重新开始（结束后的「再来一次」）。
  void restart() {
    _remaining = _total;
    _finishNotified = false;
    _begin();
  }

  /// 暂停。**必须先补算**：若恰好已经到点，直接转 finished 并触发提醒，
  /// 否则用户会把一个已经到点的计时器冻结住、永远听不到响。
  void pause() {
    if (_status != CountdownStatus.running) return;
    final deadline = _deadline;
    if (deadline == null) return;
    final left = deadline.difference(_clock());
    if (left <= Duration.zero) {
      _remaining = Duration.zero;
      _finish();
      return;
    }
    _remaining = left;
    _deadline = null;
    _ticker?.cancel();
    _ticker = null;
    _status = CountdownStatus.paused;
    notifyListeners();
  }

  /// 重置回所选时长（idle）。
  void reset() {
    _ticker?.cancel();
    _ticker = null;
    _deadline = null;
    _remaining = _total;
    _status = CountdownStatus.idle;
    _finishNotified = false;
    _lastShownSecond = -1;
    notifyListeners();
  }

  /// 回到前台时补算一次（后台定时器会被系统节流/暂停）。
  void refresh() {
    if (_status == CountdownStatus.running) _tick();
  }

  void _begin() {
    if (_remaining <= Duration.zero) _remaining = _total;
    _deadline = _clock().add(_remaining);
    _status = CountdownStatus.running;
    _lastShownSecond = displayRemaining.inSeconds;
    _ticker?.cancel();
    // 250ms 一算：暂停/到点的时刻误差不超过 1/4 秒；界面只在整秒变化时重建。
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    notifyListeners();
  }

  void _tick() {
    final deadline = _deadline;
    if (deadline == null) return;
    final left = deadline.difference(_clock());
    if (left <= Duration.zero) {
      _remaining = Duration.zero;
      _finish();
      return;
    }
    _remaining = left;
    final shown = displayRemaining.inSeconds;
    if (shown != _lastShownSecond) {
      _lastShownSecond = shown;
      notifyListeners();
    }
  }

  void _finish() {
    _ticker?.cancel();
    _ticker = null;
    _deadline = null;
    _status = CountdownStatus.finished;
    _lastShownSecond = 0;
    notifyListeners();
    if (_finishNotified) return;
    _finishNotified = true;
    onFinished?.call();
  }

  Duration _clamp(Duration value) {
    if (value < minDuration) return minDuration;
    if (value > maxDuration) return maxDuration;
    return value;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _ticker = null;
    super.dispose();
  }
}
