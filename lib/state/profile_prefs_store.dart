// 「我的」页的显示偏好（本机记忆）：头部是否固定。
//
// 2026-12-03 新增。用户反馈：背景图与资料在往上滚时会跟着收起（SliverAppBar
// 默认就是这样），希望能在设置页选择"appbar 不动，只滚动后面的内容"。
// 所以这是**可选项**，默认保持原来的折叠行为。
//
// 只存本机，不上服务端：这是"这台设备上怎么看我的页"，与账号无关，换设备各有各的。
// 持久化照 ThemeStore / PracticePrefsStore 那套：读不到 / 写不下一律静默，
// 一个显示偏好不该让「我的」页打不开。

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfilePrefsStore extends ChangeNotifier {
  /// 可选的初值只给测试用（正常路径由 [load] 从本地偏好填）。
  /// 用位置参数是为了写成 initializing formal——私有字段没法做成命名参数
  ///（`this._pinHeader` 只允许位置参数，与 ThemeStore 同一条）。
  ProfilePrefsStore([this._pinHeader = false]);

  static const _pinHeaderKey = 'profile.pinHeader';

  bool _pinHeader;

  /// 开启后「我的」页的封面与资料钉在顶部，只滚动下方内容。
  bool get pinHeader => _pinHeader;

  /// 从本地偏好读一次。启动时调一次即可。
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_pinHeaderKey);
      if (saved != null && saved != _pinHeader) {
        _pinHeader = saved;
        notifyListeners();
      }
    } catch (_) {
      // 读不到偏好不影响「我的」页
    }
  }

  Future<void> setPinHeader(bool value) async {
    if (_pinHeader == value) return;
    _pinHeader = value;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setBool(
        _pinHeaderKey,
        value,
      );
    } catch (_) {
      // 存不下只是"下次启动忘了"，不值得打扰用户
    }
  }
}
