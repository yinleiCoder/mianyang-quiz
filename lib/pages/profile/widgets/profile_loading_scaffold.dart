// 「我的」页没有档案时的加载骨架（2026-12-01）。
//
// 从 profile_page.dart 拆出来的：页面已经贴着 200 行红线，而这段只是一个
// 带 AppBar 的整屏加载态。抽出来同时也让 profile_page 的 build 更短。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_sliver_header.dart';

class ProfileLoadingScaffold extends StatelessWidget {
  const ProfileLoadingScaffold({super.key, required this.onSettings});

  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        physics: ProfileSliverHeader.scrollPhysics,
        slivers: [
          SliverAppBar(
            pinned: true,
            // 与 ProfileSliverHeader 同一口径：AppBar 里不写「我的」。
            actions: [
              Semantics(
                container: true,
                child: IconButton(
                  tooltip: '设置',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: onSettings,
                ),
              ),
            ],
          ),
          const SliverFillRemaining(
            hasScrollBody: false,
            child: LoadingState(message: '正在加载档案…'),
          ),
        ],
      ),
    );
  }
}
