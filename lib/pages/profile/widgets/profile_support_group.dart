// 「我的 → 支持与工具」组：版本更新 / 联系作者 / 意见反馈。
//
// 外观已移入设置页（2026-11-30），这里不再有外观入口。

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mianyang_quiz/pages/profile/widgets/version_update_section.dart';

/// 作者主页。只有这一处用，就先放这里（将来有第二处再上提到 values/）。
const _authorHomeUrl = 'https://yinleilei.cn';

class ProfileSupportGroup extends StatelessWidget {
  const ProfileSupportGroup({super.key});

  @override
  Widget build(BuildContext context) {
    return GroupedListCard(
      children: [
        const VersionUpdateTile(),
        EntryTile(
          carded: false,
          icon: Icons.language_outlined,
          label: '联系作者',
          subtitle: '作者主页：yinleilei.cn',
          onTap: () => launchUrl(
            Uri.parse(_authorHomeUrl),
            mode: LaunchMode.externalApplication,
          ),
        ),
        EntryTile(
          carded: false,
          icon: Icons.chat_bubble_outline_rounded,
          label: '意见反馈',
          subtitle: '遇到问题或想提建议？告诉系统管理员',
          onTap: () => context.push(AppRoutes.feedbackPath),
        ),
      ],
    );
  }
}
