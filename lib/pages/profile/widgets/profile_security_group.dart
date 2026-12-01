// 「我的 → 安全与退出」组：修改密码 / 退出登录。
//
// 退出登录保留 danger 样式；与修改密码同组，动作属性相近，放在一起更好找。

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class ProfileSecurityGroup extends StatelessWidget {
  const ProfileSecurityGroup({super.key, required this.onSignOut});

  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return GroupedListCard(
      children: [
        EntryTile(
          carded: false,
          icon: Icons.password_rounded,
          label: '修改密码',
          subtitle: '记得旧密码时走这条；忘了就用登录页的「忘记密码」',
          onTap: () => context.push(AppRoutes.changePasswordPath),
        ),
        EntryTile(
          carded: false,
          icon: Icons.logout_rounded,
          label: '退出登录',
          danger: true,
          onTap: onSignOut,
        ),
      ],
    );
  }
}
