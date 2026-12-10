// 倒计时到点的提醒：一记结束音 + 一次震动。
//
// **不接 SfxService**：那个服务受「练习音效」开关控制，关掉练习音效的老师
// 不该连课堂计时也听不见。也不共用它的 player —— 同一个 AudioPlayer 反复
// SetSourceUrl 在 Windows 上会崩（见 sfx_service.dart 文件头的堆崩溃记录），
// 这里只认一个 asset，建一个 player 就够。
//
// 播放/震动失败一律静默：设备静音、测试环境没有音频通道，都不该让
// 计时结束后弹一个错误框。

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class CountdownAlarm {
  static const _asset = 'sounds/测验全部结束.mp3';

  AudioPlayer? _player;

  /// 响一次。重复调用会从头再播。
  Future<void> ring() async {
    try {
      final player = _player ??= AudioPlayer();
      await player.play(AssetSource(_asset), mode: PlayerMode.lowLatency);
    } catch (_) {
      // 见文件头：静默
    }
    try {
      await HapticFeedback.vibrate();
    } catch (_) {
      // Windows/桌面没有震动，忽略
    }
  }

  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {
      // 静默
    }
  }

  Future<void> dispose() async {
    final player = _player;
    _player = null;
    try {
      await player?.dispose();
    } catch (_) {
      // 静默
    }
  }
}
