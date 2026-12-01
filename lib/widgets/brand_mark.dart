// 品牌标识（assets/mianyang.svg）：登录页、侧栏与首页顶栏共用一份。
//
// 2026-12-01 起是「爱心熊猫」：黑色描边 + 红色爱心。深色主题下黑色描边会融进底色，
// 因此深色时给一块白色圆角底板；浅色主题保持透明（登录页/侧栏本来就是亮底）。
//
// 为什么用 SVG 而不是位图：这张图就是网页端侧栏用的那张（public/mianyang.svg），
// 一个源两端一致；而它在 24~56px 之间变化，矢量不必按尺寸各出一档。
//
// 注意：**应用图标**走的是另一条路（windows/runner/resources/app_icon.ico 与 android 的
// mipmap），那条链路只能吃位图，见 AGENTS.md 第七节「应用图标」。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 36});

  /// 边长（正方形）。设计稿里侧栏 36、登录页 56、首页顶栏 24。
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mark = SvgPicture.asset(
      'assets/mianyang.svg',
      fit: BoxFit.contain,
    );
    if (!dark) {
      return SizedBox(width: size.r, height: size.r, child: mark);
    }
    return Container(
      width: size.r,
      height: size.r,
      padding: EdgeInsets.all(size.r * 0.08),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size.r * 0.24),
      ),
      child: mark,
    );
  }
}
