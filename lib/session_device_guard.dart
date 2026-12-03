// 登录设备会话守卫（2026-12-02，0159）。
//
// 挂在应用根（MaterialApp 之外、Provider 之内）而不是 AppShell：
//   · AppShell 的单测不带 Provider，塞进去会让每个外壳测试都要补依赖；
//   · 根节点还能覆盖"登录成功那一刻"——登录后 timer 已就绪，不必等壳重新挂载。
//
// 职责：
//   · 已登录时注册当前会话（设备名/平台/版本 + last_seen_at）；
//   · 回前台立刻心跳，前台每 60 秒一次（2026-12-03 从 5 分钟收紧：被踢后
//     5 分钟才反应，用户以为"没有反应"）；
//   · RPC 返回 false = 会话已被其他设备在「登录设备管理」里删除 → 本地登出。
//
// RPC 异常（断网、迁移未执行）一律静默：设备管理是辅助能力，不该影响刷题。

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:provider/provider.dart';

class SessionDeviceGuard extends StatefulWidget {
  const SessionDeviceGuard({super.key, required this.child});

  final Widget child;

  @override
  State<SessionDeviceGuard> createState() => _SessionDeviceGuardState();
}

class _SessionDeviceGuardState extends State<SessionDeviceGuard>
    with WidgetsBindingObserver {
  static const _heartbeat = Duration(minutes: 1);

  late final AuthStore _auth;
  late final DeviceService _devices;

  Timer? _timer;
  bool _kicking = false;
  bool _wasSignedIn = false;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthStore>();
    _devices = context.read<DeviceService>();
    WidgetsBinding.instance.addObserver(this);
    _auth.addListener(_onAuthChanged);
    _wasSignedIn = _auth.isSignedIn;
    if (_wasSignedIn) _activate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _auth.removeListener(_onAuthChanged);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_auth.isSignedIn) {
        unawaited(_beat());
        _startTimer();
      }
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _onAuthChanged() {
    final signedIn = _auth.isSignedIn;
    if (signedIn == _wasSignedIn) return;
    _wasSignedIn = signedIn;
    if (signedIn) {
      _activate();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _activate() {
    unawaited(_beat());
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_heartbeat, (_) => unawaited(_beat()));
  }

  Future<void> _beat() async {
    if (_kicking || !_auth.isSignedIn) return;
    bool alive;
    try {
      alive = await _devices.register();
    } catch (_) {
      // 断网 / 迁移未执行：不打扰。下个心跳再试。
      return;
    }
    if (alive || !mounted) return;

    // 会话已被删除：停表并本地登出（路由守卫会送用户回登录页）。
    _kicking = true;
    _timer?.cancel();
    _timer = null;
    try {
      await _auth.signOut();
    } catch (_) {
      // 断网时 signOut 可能失败：放开闸门，下个心跳再试。
      _kicking = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
