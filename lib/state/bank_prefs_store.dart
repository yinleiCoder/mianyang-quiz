// 题库浏览偏好（本机记忆）：每页显示多少道题。
//
// 2026-12-02 新增。为什么做成可调：题库行高随题干长度变化很大，同一屏在手机上
// 只能放三四道，桌面窗口却能放十几道；写死 10 道对两头都不舒服。
//
// 只存本机，不上服务端：这是"这台设备上怎么看列表"，与账号无关，换设备各有各的。
// 可设置区间是 1~50（含端点）：上限 50 不是因为 UI 放不下——每行都带着题干与选项的
// content，跨境网络下一次取几十行会明显变慢。
//
// 持久化照 ThemeStore / PracticePrefsStore 那套：读不到 / 写不下一律静默，
// 一个浏览偏好不该让题库页打不开。

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BankPrefsStore extends ChangeNotifier {
  /// [pageSize] 只给测试用（正常路径由 [load] 从本地偏好填）。
  BankPrefsStore([this._pageSize = defaultPageSize]);

  static const defaultPageSize = 10;

  /// 可设置区间（含端点）。1 = 逐题看，50 = 单页上限。
  static const minPageSize = 1;
  static const maxPageSize = 50;

  static const _pageSizeKey = 'bank.pageSize';

  int _pageSize;

  /// 题库列表每页显示多少道题。
  int get pageSize => _pageSize;

  /// 从本地偏好读一次。启动时调一次即可。
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_pageSizeKey);
      // 越界的值（旧版本存的、被工具改坏的）回落默认，不崩也不变成 0
      if (saved != null &&
          saved >= minPageSize &&
          saved <= maxPageSize &&
          saved != _pageSize) {
        _pageSize = saved;
        notifyListeners();
      }
    } catch (_) {
      // 读不到偏好不影响题库页
    }
  }

  Future<void> setPageSize(int value) async {
    if (value < minPageSize || value > maxPageSize || _pageSize == value) {
      return;
    }
    _pageSize = value;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setInt(_pageSizeKey, value);
    } catch (_) {
      // 存不下只是"下次启动忘了"，不值得打扰用户
    }
  }
}
