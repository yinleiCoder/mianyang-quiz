// 工作台入口宫格：开始练习 / 参加考试 / AI 学习路径 / 复习资料 /
// 教学工具箱 / AI 答疑 / 学情洞察。
//
// 2026-12-01 用户要求：原来的六颗全宽按钮改成 GridView（这里是 sliver 形态 SliverGrid），
// 一排 2~3 个，省空间也更好看。窄屏 2 列、宽屏 3 列。
// 同一天第二轮：开始练习改叫「开始练习」，并且与「参加考试」交换前后位置
//（练习、考试是最高频的两件事，排在头两格）；这两格的插画也放大。
//
// 2026-12-10 用户口径：**只有前两格保留熊猫插画**，其余入口改用 Material 图标；
// 同一天新增「教学工具箱」，放在「复习资料」之后（不占底部导航，理由见下）。
//
// 顺序有两处讲究，都不是排版口味：
//   · 排在统计卡**之前**：新用户首页三项统计全是 0、趋势图也是空的，
//     把入口压在下面等于让他先滚过两块空内容才找得到按钮。先给动作，再给数据。
//   · 排在 ActiveSessionCard **之后**（由 HomePage 保证）：那张卡是护栏，不是便利入口——
//     服务端每人只允许一套进行中的会话，无视它去点「开始练习」会静默作废当前进度。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/home/widgets/home_action_tile.dart';

class HomeActions extends StatelessWidget {
  const HomeActions({super.key});

  /// 三列所需的 crossAxisExtent（与全站 kWideBreakpoint=900 口径接近，
  /// 扣掉页面左右 padding 后的内容宽度）。
  static const double _minWidthForThreeColumns = 860;

  @override
  Widget build(BuildContext context) {
    final actions = <_HomeAction>[
      _HomeAction(
        slug: 'start-practice',
        label: '开始练习',
        panda: AppPandas.inspired,
        tooltip: AppShortcuts.withHint('开始练习', AppShortcuts.startPracticeHint),
        largeImage: true,
        onTap: () => safePush(context, AppRoutes.composePath),
      ),
      _HomeAction(
        // 考试入口放首页而不是底部导航：考试是"被安排的事"（老师入库了卷子才有得考），
        // 不像刷题那样随时发生，占一个常驻 tab 会把刷题挤下去。
        slug: 'exams',
        label: '参加考试',
        panda: AppPandas.cheerful,
        tooltip: AppShortcuts.withHint('参加考试', AppShortcuts.takeExamHint),
        largeImage: true,
        // safePush：避开导航分支切换中的 400ms，修"导航间快速点击偶发闪退"
        onTap: () => safePush(context, AppRoutes.examsPath),
      ),
      _HomeAction(
        // AI 学习路径：BKT 掌握度 + 推荐练习 + 专项练题/到期复习。
        // 放首页工作台而不是底部导航（底部已经 5 格，考试/资料同样走这里）。
        slug: 'learning-path',
        label: 'AI 学习路径',
        icon: Icons.route_outlined,
        onTap: () => safePush(context, AppRoutes.learningPathPath),
      ),
      _HomeAction(
        // 复习资料入口同样放首页而不是底部导航（与考试同一个判断）：
        // 底部导航已经 5 个（Material 的上限），再挤一个每个都变窄；
        // 资料是"考前集中看"的东西，不像刷题那样天天点。
        slug: 'materials',
        label: '复习资料',
        icon: Icons.folder_open_outlined,
        onTap: () => safePush(context, AppRoutes.materialsPath),
      ),
      _HomeAction(
        // 教学工具箱：教师上课用的小工具目录。入口紧挨复习资料（用户 2026-12-10
        // 要求），不进底部导航——底栏是 4 个 tab 夹中间练习 FAB，加第 5 个
        // 会把练习键挤到两个 tab 的交界上。
        slug: 'tools',
        label: '教学工具箱',
        icon: Icons.handyman_outlined,
        onTap: () => safePush(context, AppRoutes.toolsPath),
      ),
      _HomeAction(
        // AI 答疑原来占着底部导航的一格，2026-10-13 那格让给了正中间的练习 FAB
        //（用户要求：底部导航不要 AI 答疑）——窄屏从这里进，宽屏侧栏仍然有它。
        slug: 'ai',
        label: 'AI 答疑',
        // 2026-12-10 起非前两格统一用 Material 图标，与底部导航的 AI 答疑同一枚。
        icon: Icons.auto_awesome,
        // go 而不是 push：AI 答疑是底部导航的一个**分支**，切过去而不是叠一层
        //（push 会在它上面再压一个同样的页面，返回时要按两次）
        onTap: () => context.go(AppRoutes.aiPath),
      ),
      _HomeAction(
        // 「学情洞察」同样放首页：它是"偶尔看一眼"的东西（想找短板、定下一步时），
        // 天天点的是"开始练习"，不该占底部导航。
        slug: 'insight',
        label: '学情洞察',
        icon: Icons.insights,
        onTap: () => safePush(context, AppRoutes.myInsightPath),
      ),
    ];

    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.crossAxisExtent >= _minWidthForThreeColumns
            ? 3
            : 2;
        return SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: AppMetrics.gapMd.r,
            crossAxisSpacing: AppMetrics.gapMd.r,
            mainAxisExtent: 96.r,
          ),
          delegate: SliverChildBuilderDelegate((context, index) {
            final action = actions[index];
            return FadeSlideIn(
              order: 2 + index,
              child: HomeActionTile(
                key: ValueKey('home-action-${action.slug}'),
                label: action.label,
                pandaAsset: action.panda,
                icon: action.icon,
                tooltip: action.tooltip,
                largeImage: action.largeImage,
                onTap: action.onTap,
              ),
            );
          }, childCount: actions.length),
        );
      },
    );
  }
}

/// 一条入口的数据；路由回调在 build 里创建（需要 context）。
class _HomeAction {
  const _HomeAction({
    required this.slug,
    required this.label,
    required this.onTap,
    this.panda,
    this.icon,
    this.tooltip,
    this.largeImage = false,
  }) : assert((panda == null) != (icon == null), 'panda 与 icon 必须恰好给一个');

  final String slug;
  final String label;

  /// 熊猫插画（仅开始练习 / 参加考试）。
  final String? panda;

  /// Material 图标（其余入口）。
  final IconData? icon;

  final VoidCallback onTap;
  final String? tooltip;

  /// 放大插画（开始练习 / 参加考试）。
  final bool largeImage;
}
