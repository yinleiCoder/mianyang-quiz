// 「我的」页的沉浸式头部（2026-12-01；2026-12-02 按用户口径改收起态）。
//
// 结构：SliverAppBar（pinned）→ FlexibleSpaceBar → 封面（profile_cover.dart）→
// 黑色上下渐变遮罩 → 底部的用户资料。
//
// 2026-12-02 的三处口径：
//   · 头部高度 340 → 260（Android 上原来占了近 1/3 屏，用户要求矮一点）；
//   · 收起后不再是一块黑条：封面与黑色渐变随折叠淡出，露出 SliverAppBar 的
//     surface（软件背景色）；标题与两颗动作按钮同步从白色过渡到 onSurface；
//   · **收起后 AppBar 显示用户名**（展开时封面底部已有大字姓名，标题淡出避免重影）。
//
// 为什么折叠进度由页面的 ScrollController 算，而不是读 FlexibleSpaceBarSettings：
// backgroundColor / foregroundColor / systemOverlayStyle 是 SliverAppBar 自身的
// 属性，settings 只能喂给 flexibleSpace 子树。统一用一份进度，三者才同步。
//
// 不负责：封面图（profile_cover.dart）、用户资料内容（profile_header.dart）、
// 选图/上传（profile_background_picker.dart + profile_page.dart）。

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_backdrop.dart';

class ProfileSliverHeader extends StatefulWidget {
  const ProfileSliverHeader({
    super.key,
    required this.profile,
    required this.schoolName,
    required this.localBackgroundPath,
    required this.uploading,
    required this.onPickBackground,
    required this.onSettings,
    required this.controller,
  });

  final Profile profile;
  final String? schoolName;

  /// 刚选中的本地背景（立即预览）；null 时读 profile.backgroundUrl。
  final String? localBackgroundPath;

  final bool uploading;
  final VoidCallback onPickBackground;
  final VoidCallback onSettings;

  /// 页面 CustomScrollView 的控制器：按滚动偏移算折叠进度（0 = 全展开，1 = 全收起）。
  final ScrollController controller;

  /// 展开高度（设计稿像素）。260 是 2026-12-02 从 340 收下来的值。
  static const double expandedHeight = 260;

  @override
  State<ProfileSliverHeader> createState() => _ProfileSliverHeaderState();
}

class _ProfileSliverHeaderState extends State<ProfileSliverHeader> {
  double _collapse = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_syncCollapse);
    // 首帧后补一次：分支导航会保留滚动位置，重新挂载时可能已经滚过一截。
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncCollapse());
  }

  @override
  void didUpdateWidget(covariant ProfileSliverHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncCollapse);
      widget.controller.addListener(_syncCollapse);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncCollapse);
    super.dispose();
  }

  void _syncCollapse() {
    if (!mounted) return;
    final distance = ProfileSliverHeader.expandedHeight.r - kToolbarHeight;
    final offset = widget.controller.hasClients
        ? widget.controller.offset
        : 0.0;
    final next = distance <= 0 ? 1.0 : (offset / distance).clamp(0.0, 1.0);
    if ((next - _collapse).abs() < 0.001) return;
    setState(() => _collapse = next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pagePadding = AppMetrics.pagePadding.r;
    final t = _collapse;

    // 展开（白字压封面）→ 收起（onSurface 压在 surface 上）的同步过渡。
    final foreground = Color.lerp(Colors.white, scheme.onSurface, t)!;
    final coverOpacity = 1 - t;
    final overlayStyle = t < 0.5
        ? SystemUiOverlayStyle.light
        : (theme.brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark);

    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: ProfileSliverHeader.expandedHeight.r,
      automaticallyImplyLeading: false,
      // 收起后的底色 = 软件背景色（封面淡出后露出的就是它）。
      backgroundColor: scheme.surface,
      foregroundColor: foreground,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: overlayStyle,
      // 收起后显示用户名；展开时封面底部已有大字姓名。
      title: Opacity(
        opacity: t,
        child: Text(
          widget.profile.name.isEmpty ? '我的' : widget.profile.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
        ),
      ),
      actions: [
        // 两颗相邻 Tooltip 各包一层 Semantics(container: true)：Windows 无障碍桥
        // 会把相邻 Tooltip 的语义节点并成一个，第二个气泡变成孤儿
        //（flutter/flutter#197194，与 practice_icon_action 同一处理）。
        Semantics(
          container: true,
          child: IconButton(
            tooltip: '更换背景',
            color: foreground,
            onPressed: widget.uploading ? null : widget.onPickBackground,
            icon: widget.uploading
                ? SizedBox(
                    width: 20.r,
                    height: 20.r,
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      ),
                    ),
                  )
                : const Icon(Icons.photo_camera_back_outlined),
          ),
        ),
        Semantics(
          container: true,
          child: IconButton(
            tooltip: '设置',
            color: foreground,
            onPressed: widget.onSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        // 封面随收起淡出，让出 AppBar 的 surface 底色；资料区一并淡出（标题接手）。
        background: ProfileBackdrop(
          profile: widget.profile,
          schoolName: widget.schoolName,
          localBackgroundPath: widget.localBackgroundPath,
          opacity: coverOpacity,
          pagePadding: pagePadding,
        ),
      ),
    );
  }
}
