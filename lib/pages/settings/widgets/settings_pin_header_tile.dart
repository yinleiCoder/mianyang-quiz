// 设置页「我的页面固定头部」开关（2026-12-03）。
//
// 用户反馈：往上滚时「我的」页的背景图与资料会跟着收起，希望只滚动后面的内容、
// appbar 不动。开关打开后「我的」页改用 ProfileFixedHeader（不折叠）；
// 默认关，保持原来的 SliverAppBar 行为。
//
// 只负责显示与改写；读写都在 ProfilePrefsStore（本机偏好）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:provider/provider.dart';

class SettingsPinHeaderTile extends StatelessWidget {
  const SettingsPinHeaderTile({super.key});

  @override
  Widget build(BuildContext context) {
    final pinHeader = context.select<ProfilePrefsStore, bool>(
      (prefs) => prefs.pinHeader,
    );
    final scheme = Theme.of(context).colorScheme;

    return SwitchListTile(
      // 与同组的 EntryTile 一致：40 的图标徽标 + 标签用 label 字阶。
      secondary: const DuoIconBadge(
        icon: Icons.push_pin_outlined,
        size: 40,
        filled: false,
      ),
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppMetrics.gapLg.r,
        vertical: AppMetrics.gapXs.r,
      ),
      value: pinHeader,
      onChanged: (value) =>
          context.read<ProfilePrefsStore>().setPinHeader(value),
      title: Text(
        '「我的」页固定头部',
        style: AppTextStyles.label(context).copyWith(color: scheme.onSurface),
      ),
      subtitle: Text(
        '开启后封面与资料不随滚动移走，只滚动下方内容',
        style: AppTextStyles.caption(context)
            .copyWith(color: scheme.onSurfaceVariant),
      ),
    );
  }
}
