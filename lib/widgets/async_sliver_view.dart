// 异步三态的 **sliver** 渲染器（2026-12-01，首页改 Sliver 时加的）。
//
// 与 async_view.dart 的分工：那个返回普通 Widget（加载/错误撑满内容区），
// 这里返回 Sliver —— 加载与失败用 SliverFillRemaining 占满剩余视口，
// 数据态把绘制交给调用方（调用方返回 SliverToBoxAdapter / SliverGrid 等）。
//
// 为什么不在 AsyncView 里兼容 sliver：两者的父级类型完全不同
//（Column/ListView 要 Widget；CustomScrollView 只收 sliver），
// 混在一个组件里会逼调用方在运行时判断父级，反而更容易出错。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/widgets/error_state.dart';
import 'package:mianyang_quiz/widgets/loading_state.dart';

class AsyncSliverView<T> extends StatelessWidget {
  const AsyncSliverView({
    super.key,
    required this.state,
    required this.sliverBuilder,
    this.loadingMessage,
    this.onRetry,
    this.errorTitle,
  });

  final AsyncValue<T> state;

  /// 有数据时返回一个 sliver（通常直接返回调用方的 sliver 列表片段）。
  final Widget Function(T value) sliverBuilder;

  final String? loadingMessage;
  final VoidCallback? onRetry;
  final String? errorTitle;

  @override
  Widget build(BuildContext context) => switch (state) {
    AsyncLoading<T>() => SliverFillRemaining(
      hasScrollBody: false,
      child: LoadingState(message: loadingMessage),
    ),
    AsyncFailure<T>(:final error) => SliverFillRemaining(
      hasScrollBody: false,
      child: ErrorState(
        message: error.message,
        title: errorTitle,
        onRetry: onRetry,
      ),
    ),
    AsyncData<T>(:final value) => sliverBuilder(value),
  };
}
