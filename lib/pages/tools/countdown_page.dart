// 课堂倒计时页：把控制器、到点提醒、屏幕常亮与全屏投影接在一起。
//
// 计时逻辑在 state/countdown_controller.dart；这里只做"副作用"：
//   · 运行或全屏期间保持屏幕常亮（wakelock_plus，失败静默）；
//   · 回到前台时补算一次（后台定时器会被系统节流）；
//   · 全屏投影隐藏 AppBar/系统栏，返回键先退全屏再退页面；
//   · 到点响铃 + 震动（默认 CountdownAlarm，测试可注入 onAlarm）。
//
// 三个可选参数只给测试注入：clock / onAlarm / onWakeLock。生产不传。

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/tools/state/countdown_alarm.dart';
import 'package:mianyang_quiz/pages/tools/state/countdown_controller.dart';
import 'package:mianyang_quiz/pages/tools/widgets/countdown_immersive.dart';
import 'package:mianyang_quiz/pages/tools/widgets/countdown_view.dart';
import 'package:mianyang_quiz/pages/tools/widgets/custom_duration_dialog.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class CountdownPage extends StatefulWidget {
  const CountdownPage({super.key, this.clock, this.onAlarm, this.onWakeLock});

  final DateTime Function()? clock;
  final Future<void> Function()? onAlarm;
  final Future<void> Function(bool keepAwake)? onWakeLock;

  @override
  State<CountdownPage> createState() => _CountdownPageState();
}

class _CountdownPageState extends State<CountdownPage>
    with WidgetsBindingObserver {
  late final CountdownController _controller;
  CountdownAlarm? _alarm;
  bool _immersive = false;
  bool _awake = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.onAlarm == null) _alarm = CountdownAlarm();
    _controller = CountdownController(clock: widget.clock, onFinished: _ring);
    _controller.addListener(_syncAwake);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_syncAwake);
    _controller.dispose();
    if (_immersive) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    if (_awake) _applyAwake(false);
    unawaited(_alarm?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _controller.refresh();
    // 系统可能在后台清掉常亮标记，回到前台强制重设一次。
    _syncAwake(force: true);
  }

  void _ring() {
    final injected = widget.onAlarm;
    if (injected != null) {
      unawaited(injected());
      return;
    }
    final alarm = _alarm;
    if (alarm != null) unawaited(alarm.ring());
  }

  /// 运行中或全屏时保持屏幕常亮；只在目标值变化时调插件。
  void _syncAwake({bool force = false}) {
    final desired = _controller.isRunning || _immersive;
    if (!force && desired == _awake) return;
    _applyAwake(desired);
  }

  void _applyAwake(bool keepAwake) {
    _awake = keepAwake;
    final injected = widget.onWakeLock;
    if (injected != null) {
      unawaited(injected(keepAwake));
      return;
    }
    unawaited(_setWakelock(keepAwake));
  }

  Future<void> _setWakelock(bool enabled) async {
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // 桌面/测试环境可能没有实现；常亮失败不影响倒计时。
    }
  }

  void _setImmersive(bool value) {
    if (value == _immersive) return;
    setState(() => _immersive = value);
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      ),
    );
    _syncAwake();
  }

  Future<void> _pickCustom() async {
    final picked = await CustomDurationDialog.show(
      context,
      initial: _controller.total,
    );
    if (picked == null || !mounted) return;
    _controller.select(picked);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_immersive,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _immersive) _setImmersive(false);
      },
      child: Scaffold(
        appBar: _immersive
            ? null
            : AppBar(
                title: const Text('倒计时'),
                actions: [
                  Semantics(
                    container: true,
                    child: IconButton(
                      tooltip: '全屏投影',
                      icon: const Icon(Icons.fullscreen_rounded),
                      onPressed: () => _setImmersive(true),
                    ),
                  ),
                ],
              ),
        body: _immersive
            // 全屏形态同样必须订阅控制器：它每秒 notify 一次，没人重建的话
            // 数字/进度环/闪烁/开始暂停图标会停在进入全屏那一刻。
            ? ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => CountdownImmersive(
                  controller: _controller,
                  onExit: () => _setImmersive(false),
                ),
              )
            : SafeArea(
                child: ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) => MaxWidthBox(
                    maxWidth: 560,
                    child: Padding(
                      padding: EdgeInsets.all(AppMetrics.pagePadding.r),
                      child: CountdownView(
                        controller: _controller,
                        onCustom: _pickCustom,
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
