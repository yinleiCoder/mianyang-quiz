// PageView ↔ index 的双向同步。
//
// 唯一持有 PageController 的地方。练习/考试都只把 runner.index 当唯一事实来源：
//   · 外部改 index（上一题/下一题/答题卡跳转/自动跳题）→ didUpdateWidget 动画到新页；
//   · 用户左右滑动 → onPageChanged 回调 → 父层 runner.jumpTo(page)；
//   · 重建时 controller 已在目标页就不再动画，避免"滑完又自动补一次"的回声。
//
// ⚠ 程序化跳页**不会**回调 onPageChanged：PageView 在 animateToPage 期间会逐页
// 跨过中间页，若把它们写回 runner，答题卡的当前题高亮会沿中间题号闪一遍。
// 跳转目标已经由调用方先写进 index；动画停稳后由 onSettled 通知父层（收键盘）。
//
// 不持有任何题目状态：离屏页由 itemBuilder 从 runner 重建即可。

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

class SyncedPageView extends StatefulWidget {
  const SyncedPageView({
    super.key,
    required this.index,
    required this.itemCount,
    required this.itemBuilder,
    this.onPageChanged,
    this.onSettled,
  });

  /// 当前页（唯一事实来源在调用方的 runner）。
  final int index;

  final int itemCount;

  final IndexedWidgetBuilder itemBuilder;

  /// 用户滑动（或动画被打断后）真实落到的页码。调用方应把它写回 runner。
  ///
  /// 程序化跳页不会触发它——那时调用方已经把 index 改成目标页了。
  final ValueChanged<int>? onPageChanged;

  /// 任何滚动停稳后调用（程序化动画结束、用户松手、动画被打断）。
  /// 父层用它收走输入焦点，免得软键盘压在新题上。
  final VoidCallback? onSettled;

  @override
  State<SyncedPageView> createState() => _SyncedPageViewState();
}

class _SyncedPageViewState extends State<SyncedPageView> {
  late final PageController _controller;

  /// 正在进行的程序化跳页的目标页；非空期间 onPageChanged 一律不上抛。
  int? _programmaticTarget;

  /// 我们自己发起的 animateToPage 是否还在跑。
  ///
  /// 不能读 ScrollPosition.activity（protected）：用一个显式标记判断
  /// 「目标与当前 round 页相同、但旧动画还没走完」的情况。
  bool _programmaticAnimationRunning = false;

  /// 用户的手指/鼠标正在拖动。此时外部改 index 要让位，等 ScrollEnd 再对齐。
  bool _userScrollInProgress = false;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.index);
  }

  @override
  void didUpdateWidget(SyncedPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index == oldWidget.index) return;
    if (_userScrollInProgress) {
      // 用户正在滑：外部 index 让位，ScrollEnd 按真实页对齐。
      _programmaticTarget = null;
      return;
    }
    // 立即作废旧目标：下一次 build 之前，旧动画的 tick 仍可能上报旧目标页。
    _programmaticTarget = widget.index;
    // 布局完成后再动画：首帧 controller 还没 attach，直接 animateToPage 会抛。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) {
        _programmaticTarget = null;
        return;
      }
      if (_userScrollInProgress) {
        _programmaticTarget = null;
        return;
      }
      final current = _controller.page?.round();
      final animating = _programmaticAnimationRunning;
      if (current == widget.index && !animating) {
        _programmaticTarget = null;
        return;
      }
      // 目标可能与当前 round 页相同但仍有旧动画在跑（例如动画去 7 的途中又
      // 跳回 5）：必须再调一次 animateToPage 把旧 activity 替换掉，否则会停在 7。
      _programmaticTarget = widget.index;
      _programmaticAnimationRunning = true;
      _controller.animateToPage(
        widget.index,
        duration: AppMotion.medium,
        curve: AppMotion.standard,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handlePageChanged(int page) {
    // 程序化跳页期间：中间页与目标页都不写回 runner。
    if (_programmaticTarget != null) return;
    widget.onPageChanged?.call(page);
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    // 只认 PageView 自己的滚动；题目内容里的竖向 Scrollable 会冒泡上来。
    if (notification.depth != 0) return false;

    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      // 用户接管：程序化动画不再拥有 index，后续按真实滑动上报。
      _userScrollInProgress = true;
      _programmaticTarget = null;
      _programmaticAnimationRunning = false;
      return false;
    }

    if (notification is ScrollEndNotification) {
      _userScrollInProgress = false;
      _programmaticTarget = null;
      _programmaticAnimationRunning = false;
      final metrics = notification.metrics;
      if (metrics is PageMetrics) {
        final page = metrics.page?.round();
        // 按住/滚轮打断，或 PageView 内部的 _lastReportedPage 已经前进而不再
        // 回调 onPageChanged 时，这里兜底把 runner 对齐到真实页。
        if (page != null && page != widget.index) {
          widget.onPageChanged?.call(page);
        }
      }
      widget.onSettled?.call();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final ambient = ScrollConfiguration.of(context);

    // Windows 上鼠标拖不动 PageView：Flutter 默认的拖拽设备只有触控、触控笔、
    // 触控板与 unknown，**鼠标被刻意排除**（为了不破坏文字拖选）。
    // 刷题页要求"左右滑动翻题"，所以只给这一层 PageView 打开鼠标；
    // 每一页内部再恢复默认行为，题目里的文字仍然可以用鼠标拖选。
    return ScrollConfiguration(
      behavior: ambient.copyWith(
        dragDevices: {...ambient.dragDevices, PointerDeviceKind.mouse},
      ),
      child: NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        child: PageView.builder(
          controller: _controller,
          itemCount: widget.itemCount,
          onPageChanged: _handlePageChanged,
          itemBuilder: (context, index) => ScrollConfiguration(
            behavior: ambient,
            child: widget.itemBuilder(context, index),
          ),
        ),
      ),
    );
  }
}
