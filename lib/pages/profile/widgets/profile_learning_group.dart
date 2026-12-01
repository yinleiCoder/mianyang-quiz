// 「我的 → 学习与成长」组：学习画像入口。
//
// 2026-11-30 用户要求：从「我的」也要能进详情页（首页那张卡只是摘要，
// 详情页才有同学对比与指标算法说明）。
//
// 单独成文件而不是直接写进 profile_page.dart：后者已 178 行，
// 而在页面里加一组「标题 + 分组卡」会顶到 200 行上限。

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class ProfileLearningGroup extends StatelessWidget {
  const ProfileLearningGroup({super.key});

  @override
  Widget build(BuildContext context) {
    return GroupedListCard(
      children: [
        EntryTile(
          carded: false,
          icon: Icons.radar_rounded,
          label: '学习画像',
          subtitle: '六轴画像 · 同班同学对比 · 指标算法',
          onTap: () => context.push(AppRoutes.learningProfilePath),
        ),
      ],
    );
  }
}
