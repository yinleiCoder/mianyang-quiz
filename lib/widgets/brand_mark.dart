// 品牌标识（assets/mianyang.svg）：登录页、侧栏与首页顶栏共用一份。
//
// 2026-12-02 起是「职教高考联盟」：深蓝/钢蓝字形，自带米色几何圆角底——深浅主题都清楚，
// 不需要额外的白色底板（旧爱心熊猫是黑色描边，深色主题下必须垫白板才看得见）。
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
    return SizedBox(
      width: size.r,
      height: size.r,
      child: SvgPicture.asset(
        'assets/mianyang.svg',
        fit: BoxFit.contain,
      ),
    );
  }
}
