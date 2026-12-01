// 练习偏好（本机记忆）：打乱选项顺序 + 答对后是否自动跳下一题。
//
// 2026-11-30 起两项都收进设置页，不再散落在开始练习页/练习页顶栏。
// 打乱默认**关闭**（用户口径）；自动跳转默认开，只由即时练习消费：
// 批量练习不逐题判定，顺序练习（0090）也刻意不自动跳。
// 考试永远不打乱选项（与印出来的卷子一致），本 Store 的 shuffle 不作用于考试。
//
// 持久化照 ThemeStore / SfxService 那套：读不到 / 写不下一律静默。
// 一个偏好不该让练习页打不开。

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PracticePrefsStore extends ChangeNotifier {
  /// 可选的初值只给测试用（正常路径由 [load] 从本地偏好填）。
  /// 用位置参数是为了写成 initializing formal——私有字段没法做成命名参数
  /// （`this._autoAdvance` 只允许位置参数），命名参数形式会被
  /// prefer_initializing_formals 一直报（与 ThemeStore 同一条）。
  PracticePrefsStore([this._autoAdvance = true, this._shuffleOptions = false]);

  static const _autoAdvanceKey = 'practice.autoAdvance';
  static const _shuffleKey = 'practice.shuffleOptions';

  bool _autoAdvance;
  bool _shuffleOptions;

  /// 即时练习答对后是否自动进入下一题。默认开。
  bool get autoAdvance => _autoAdvance;

  /// 练习时是否打乱选项顺序。默认关（2026-11-30 用户口径）。
  bool get shuffleOptions => _shuffleOptions;

  /// 从本地偏好读一次。启动时调一次即可。
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedAuto = prefs.getBool(_autoAdvanceKey);
      final savedShuffle = prefs.getBool(_shuffleKey);
      var changed = false;
      if (savedAuto != null && savedAuto != _autoAdvance) {
        _autoAdvance = savedAuto;
        changed = true;
      }
      if (savedShuffle != null && savedShuffle != _shuffleOptions) {
        _shuffleOptions = savedShuffle;
        changed = true;
      }
      if (changed) notifyListeners();
    } catch (_) {
      // 读不到偏好不影响任何功能
    }
  }

  Future<void> setAutoAdvance(bool value) async {
    if (_autoAdvance == value) return;
    _autoAdvance = value;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setBool(
        _autoAdvanceKey,
        value,
      );
    } catch (_) {
      // 存不下只是"下次启动忘了"，不值得打扰用户
    }
  }

  Future<void> setShuffleOptions(bool value) async {
    if (_shuffleOptions == value) return;
    _shuffleOptions = value;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setBool(_shuffleKey, value);
    } catch (_) {
      // 同上
    }
  }
}
