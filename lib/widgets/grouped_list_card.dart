// 分组列表：同组的多行共用一个圆角外框（参考「不背单词」的我的内容页）。
//
// 只负责外框；行本身（EntryTile / SwitchListTile / 自定义）由调用方给。
// 「我的」页与设置页共用这一份，避免两处圆角/描边各写各的。
//
// 2026-11-30 用户要求：**同组内不要内边框与分隔线**。行与行靠留白和图标区分——
// 一组三行加两条线，看起来就是三张被粘在一起的卡片，而不是一组。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';

class GroupedListCard extends StatelessWidget {
  const GroupedListCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.contentCard(scheme),
        borderRadius: BorderRadius.circular(AppMetrics.radiusCard.r),
        border: Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      // InkWell 的水波纹需要 Material 祖先（与 ComposeOptions 的说明同一条）
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
