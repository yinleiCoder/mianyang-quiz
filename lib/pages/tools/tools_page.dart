// 教学工具箱：把所有课堂小工具收在一页，用宫格卡片展示。
//
// 入口在首页工作台「复习资料」之后（全屏页，不占底部导航的 4 个 tab）。
// 目前只有「倒计时」可用，其余三张是「敬请期待」占位卡——先把版式定下来，
// 后续加工具只需往 _tools 里加一项并补路由。
//
// 卡片不复用首页的 HomeActionTile：那个在 pages/home 模块里，跨模块 import
// 会被架构守卫拦下；两者的语义也不同（首页是高频入口，这里是工具目录）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/tools/widgets/tool_card.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class ToolsPage extends StatelessWidget {
  const ToolsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('教学工具箱')),
      body: SafeArea(
        child: MaxWidthBox(
          maxWidth: AppMetrics.pageWideMaxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppMetrics.pagePadding.r,
                  AppMetrics.gapLg.r,
                  AppMetrics.pagePadding.r,
                  0,
                ),
                child: Text(
                  '备课与上课时随手用的小工具',
                  style: AppTextStyles.caption(context)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // 与首页宫格同一套断点：860 是「三列」的内容宽度阈值。
                    final columns = constraints.maxWidth >= 860
                        ? 4
                        : (constraints.maxWidth >= 600 ? 3 : 2);
                    return GridView.builder(
                      padding: EdgeInsets.fromLTRB(
                        AppMetrics.pagePadding.r,
                        AppMetrics.gapMd.r,
                        AppMetrics.pagePadding.r,
                        AppMetrics.gapXl.r,
                      ),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: AppMetrics.gapMd.r,
                        crossAxisSpacing: AppMetrics.gapMd.r,
                        mainAxisExtent: 140.r,
                      ),
                      itemCount: _tools.length,
                      itemBuilder: (context, index) {
                        final tool = _tools[index];
                        return ToolCard(
                          key: ValueKey('tool-card-${tool.slug}'),
                          icon: tool.icon,
                          label: tool.label,
                          caption: tool.caption,
                          onTap: tool.slug == 'countdown'
                              ? () => context.push(AppRoutes.countdownPath)
                              : null,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tool {
  const _Tool({
    required this.slug,
    required this.icon,
    required this.label,
    required this.caption,
  });

  final String slug;
  final IconData icon;
  final String label;
  final String caption;
}

const List<_Tool> _tools = [
  _Tool(
    slug: 'countdown',
    icon: Icons.timer_outlined,
    label: '倒计时',
    caption: '控制课堂环节时长，可全屏投影',
  ),
  _Tool(
    slug: 'random-picker',
    icon: Icons.casino_outlined,
    label: '随机点名',
    caption: '从名单里随机抽一位同学',
  ),
  _Tool(
    slug: 'stopwatch',
    icon: Icons.shutter_speed,
    label: '秒表计时',
    caption: '记录讨论与活动用时',
  ),
  _Tool(
    slug: 'random-groups',
    icon: Icons.groups_outlined,
    label: '随机分组',
    caption: '把全班快速分成小组',
  ),
];
