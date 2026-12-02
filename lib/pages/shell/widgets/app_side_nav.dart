// 宽屏下的侧边导航栏。
//
// 与底部导航是同一份目标列表（nav_destinations.dart），只是形态不同：
// 宽屏上把主导航竖起来放左侧更符合桌面习惯，也把纵向空间全留给内容。
//
// 形态按 M3 的 NavigationDrawer：左上是品牌区，下面是条目列表；选中项用
// secondaryContainer 的圆角块突出（M3 里"当前目的地"用的正是这一对角色），
// 且图标换成实心版本——不只靠颜色区分选中态（色盲用户也看得出）。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/shell/widgets/nav_destinations.dart';
import 'package:mianyang_quiz/pages/shell/widgets/nav_shortcut.dart';
import 'package:mianyang_quiz/pages/shell/widgets/side_nav_item.dart';

class AppSideNav extends StatelessWidget {
  const AppSideNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    this.wrongCount = 0,
    this.hasUpdate = false,
  });

  /// 侧栏宽度。定死而不是按比例：导航栏的宽度应当稳定，
  /// 跟着窗口变宽会让条目文字每次拖拽窗口都重排。
  static const double width = 232;

  final int currentIndex;
  final ValueChanged<int> onSelect;

  /// 「错题本」徽章的错题数；0 不显示。
  final int wrongCount;

  /// 「我的」是否会显示新版本红点。
  final bool hasUpdate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      width: width,
      decoration: BoxDecoration(
        // Windows 亮色下取纯白、其余取 surfaceContainer（规则与理由见 AppSurfaces）。
        // 别在这里改成写死的颜色：暗色模式会跟着一起白掉。
        color: AppSurfaces.sideNav(theme),
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Brand(theme: theme),
            const SizedBox(height: AppMetrics.gapSm),
            // 条目区**必须可滚动**：侧栏是"宽但可以很矮"的那一档，
            // 窗口被拖矮时固定高度的 Column 会直接 RenderFlex 溢出，
            // 整块导航跟着错位。条目从 5 个涨到 7 个之后这条更要紧。
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  for (var i = 0; i < kNavDestinations.length; i++) ...[
                    SideNavItem(
                      label: kNavDestinations[i].label,
                      icon: kNavDestinations[i].icon,
                      activeIcon: kNavDestinations[i].activeIcon,
                      selected: i == currentIndex,
                      onTap: () => onSelect(i),
                      badge: _badgeFor(i),
                      badgeSemantics: _badgeSemanticsFor(i),
                    ),
                    // 快捷入口（开始练习 / 参加考试）插在**题库下面**（用户 2026-10-12 要求）：
                    // 「看题 → 开练 / 去考试」本来就是同一串动作，中间夹着 AI 答疑与记录
                    // 反而把这条线切断了。i == 1 就是题库，挪动 kNavDestinations 的顺序时
                    // 这个下标要跟着改。
                    if (i == 1)
                      // 它们 push 一个整页、不是切分支，所以**永远不是选中态**。
                      for (final shortcut in kNavShortcuts)
                        // 快捷入口是相邻的两枚 Tooltip：各自成语义容器，
                        // 避免 Windows 无障碍桥把它们合并（flutter/flutter#197194）。
                        Semantics(
                          container: true,
                          child: Tooltip(
                            message: AppShortcuts.withHint(
                              shortcut.label,
                              shortcut.hint,
                            ),
                            child: SideNavItem(
                              label: shortcut.label,
                              icon: shortcut.icon,
                              activeIcon: shortcut.icon,
                              selected: false,
                              // 走 safePush：避开分支切换中那 400ms，
                              // 用户反馈在导航间快速点击「参加考试」偶发闪退。
                              onTap: () => safePush(context, shortcut.path),
                            ),
                          ),
                        ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 分支 → 徽章构造器。只有错题本与「我的」两个位置有徽章。
  ///
  /// 徽章对读屏排除：Badge 的 Text 会生成语义节点，数量动态变化时在 Windows
  /// 无障碍桥上容易触发 AXTree 更新失败；数量由 SideNavItem 的 badgeSemantics
  /// 拼进整行的标签里。
  Widget Function(Widget icon)? _badgeFor(int branch) {
    if (branch == kWrongBookBranch && wrongCount > 0) {
      return (icon) => ExcludeSemantics(
        child: Badge.count(count: wrongCount, maxCount: 99, child: icon),
      );
    }
    if (branch == kProfileBranch && hasUpdate) {
      return (icon) =>
          ExcludeSemantics(child: Badge(smallSize: 8, child: icon));
    }
    return null;
  }

  String? _badgeSemanticsFor(int branch) {
    if (branch == kWrongBookBranch && wrongCount > 0) {
      return '有 $wrongCount 道错题';
    }
    if (branch == kProfileBranch && hasUpdate) return '有新版本';
    return null;
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppMetrics.gapLg,
        AppMetrics.gapLg,
        AppMetrics.gapLg,
        0,
      ),
      child: Row(
        children: [
          // 品牌标识直接用矢量图（与网页端侧栏同一张），不再用 Material 图标示意
          const BrandMark(size: 36),
          const SizedBox(width: AppMetrics.gapMd),
          Expanded(
            // 与网页端侧栏一致的两行品牌块：名称 + 标语
            //（components/app-sidebar.jsx:366-371，标语逐字相同）。
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '职教高考联盟',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '多校共建 · 全市共享',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
