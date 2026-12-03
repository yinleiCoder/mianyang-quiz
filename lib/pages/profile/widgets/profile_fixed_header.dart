// 「我的」页的**固定**头部（设置里开启「固定头部」后使用，2026-12-03）。
//
// 与 ProfileSliverHeader 的展开态长得一样（同一套 ProfileBackdrop），区别是不折叠：
// 整个头部钉在页面顶部，只有下方内容滚动。用户口径原话是"只滚动 appbar 后面的
// 内容，appbar 不动"——所以默认的 SliverAppBar 折叠行为保持不变，这只是可选项。
//
// 没有 SliverAppBar 就没有 actions 槽位：两颗动作按钮由 ProfileHeaderActions
// 自己叠在封面右上角（与 appbar 里同样的位置：状态栏下方、垂直居中）。
//
// 高度与折叠态展开时一致：SliverAppBar 的 expandedHeight 不含状态栏，
// 实际占的是 expandedHeight + topPadding。
//
// 不负责：折叠进度与收起态标题（profile_sliver_header.dart）、选图/上传
// （profile_background_picker.dart + profile_page.dart）。

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_backdrop.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_header_actions.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_sliver_header.dart';

class ProfileFixedHeader extends StatelessWidget {
  const ProfileFixedHeader({
    super.key,
    required this.profile,
    required this.schoolName,
    required this.localBackgroundPath,
    required this.uploading,
    required this.onPickBackground,
    required this.onSettings,
  });

  final Profile profile;
  final String? schoolName;

  /// 刚选中的本地背景（立即预览）；null 时读 profile.backgroundUrl。
  final String? localBackgroundPath;

  final bool uploading;
  final VoidCallback onPickBackground;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final pagePadding = AppMetrics.pagePadding.r;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // 固定态永远压着封面，状态栏图标一直是浅色（折叠态在收起后才换深色）。
      value: SystemUiOverlayStyle.light,
      child: SizedBox(
        height: ProfileSliverHeader.expandedHeight.r + topInset,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ProfileBackdrop(
              profile: profile,
              schoolName: schoolName,
              localBackgroundPath: localBackgroundPath,
              opacity: 1,
              pagePadding: pagePadding,
            ),
            // 与 SliverAppBar 的 actions 同位：状态栏下方、靠右，
            // 56 高的工具栏里垂直居中（IconButton 自身 48 高）。
            Positioned(
              top: topInset,
              right: 0,
              height: kToolbarHeight,
              child: Align(
                alignment: Alignment.centerRight,
                child: ProfileHeaderActions(
                  foreground: Colors.white,
                  uploading: uploading,
                  onPickBackground: onPickBackground,
                  onSettings: onSettings,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
