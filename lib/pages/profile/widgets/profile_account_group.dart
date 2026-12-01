// 「我的 → 账号与身份」组：编辑资料 / 修改就读信息 / 申请教师身份。
//
// 2026-11-30 重排为 GroupedListCard：同组共用一个圆角 border（参考不背单词的我的内容页）。
// 申请教师身份仍用 onTap=null 防连点，并在右侧显示转圈。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class ProfileAccountGroup extends StatelessWidget {
  const ProfileAccountGroup({
    super.key,
    required this.profile,
    required this.requesting,
    required this.onRequestTeacher,
  });

  final Profile profile;
  final bool requesting;
  final VoidCallback onRequestTeacher;

  @override
  Widget build(BuildContext context) {
    final identity = profile.identityValue;

    return GroupedListCard(
      children: [
        EntryTile(
          carded: false,
          icon: Icons.edit_outlined,
          label: '编辑资料',
          subtitle: '姓名、学校、头像',
          onTap: () => context.push(AppRoutes.editProfilePath),
        ),
        if (identity != Identity.teacher)
          EntryTile(
            carded: false,
            icon: Icons.badge_outlined,
            label: '修改就读信息',
            subtitle: '入学年份、专业、班级',
            onTap: () => context.push(AppRoutes.editProfilePath),
          ),
        if (identity == Identity.student)
          EntryTile(
            carded: false,
            icon: Icons.school_outlined,
            label: '申请教师身份',
            subtitle: '需先绑定学校；通过后可以出题、参与审批',
            onTap: requesting ? null : onRequestTeacher,
            trailing: requesting
                ? SizedBox(
                    width: 20.r,
                    height: 20.r,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
          ),
      ],
    );
  }
}
