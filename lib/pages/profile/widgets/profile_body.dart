// 「我的」页的主体：两种头部布局二选一。
//
//   · 默认（pinHeader = false）：整页 CustomScrollView，头部是 SliverAppBar，
//     往上滚时封面与资料跟着收起（折叠进标题栏）；
//   · 固定（pinHeader = true）：头部是 ProfileFixedHeader，钉在页面顶部，
//     只有下方内容滚动（2026-12-03 用户口径，开关在设置页）。
//
// 从 profile_page.dart 拆出：页面本身还要管学校查询、背景上传与退出登录，
// 再塞下两种布局就会顶到 200 行上限。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_content_slivers.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_fixed_header.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_sliver_header.dart';

class ProfileBody extends StatelessWidget {
  const ProfileBody({
    super.key,
    required this.profile,
    required this.schoolName,
    required this.localBackgroundPath,
    required this.uploading,
    required this.onPickBackground,
    required this.onSettings,
    required this.pinHeader,
    required this.controller,
    required this.requesting,
    required this.onRequestTeacher,
    required this.onSignOut,
  });

  final Profile profile;
  final String? schoolName;
  final String? localBackgroundPath;
  final bool uploading;
  final VoidCallback onPickBackground;
  final VoidCallback onSettings;

  /// 是否固定头部（本机偏好，见 ProfilePrefsStore）。
  final bool pinHeader;

  /// 页面 CustomScrollView 的控制器：折叠态用它算进度。
  final ScrollController controller;

  final bool requesting;
  final VoidCallback onRequestTeacher;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final content = ProfileContentSlivers(
      profile: profile,
      requesting: requesting,
      onRequestTeacher: onRequestTeacher,
      onSignOut: onSignOut,
    );

    if (pinHeader) {
      return Scaffold(
        body: Column(
          children: [
            ProfileFixedHeader(
              profile: profile,
              schoolName: schoolName,
              localBackgroundPath: localBackgroundPath,
              uploading: uploading,
              onPickBackground: onPickBackground,
              onSettings: onSettings,
            ),
            // 头部不参与滚动，内容在自己的视口里滚。
            Expanded(
              child: CustomScrollView(
                controller: controller,
                physics: ProfileSliverHeader.scrollPhysics,
                slivers: [content],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        controller: controller,
        physics: ProfileSliverHeader.scrollPhysics,
        slivers: [
          ProfileSliverHeader(
            profile: profile,
            schoolName: schoolName,
            localBackgroundPath: localBackgroundPath,
            uploading: uploading,
            onPickBackground: onPickBackground,
            onSettings: onSettings,
            controller: controller,
          ),
          content,
        ],
      ),
    );
  }
}
