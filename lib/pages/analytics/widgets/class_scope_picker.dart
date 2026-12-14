// 成绩榜 / 试题分析的「学校 → 班级」级联选择（纯展示，数据与回调由页面传入）。
//
// 教师（非系统管理员）学校只有本校一项，显示为只读行；系统管理员可在学校下拉里切换，
// 班级列表随 schoolId 过滤。停用班保留并标注，历史场次仍可能落在这些班里。
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/entity/entity.dart';

class ClassScopePicker extends StatelessWidget {
  const ClassScopePicker({
    super.key,
    required this.schools,
    required this.classes,
    required this.schoolId,
    required this.classId,
    required this.onSchoolChanged,
    required this.onClassChanged,
  });

  final List<School> schools;
  final List<SchoolClass> classes;
  final String? schoolId;
  final String? classId;
  final ValueChanged<String> onSchoolChanged;
  final ValueChanged<String> onClassChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inSchool = [
      for (final c in classes)
        if (c.schoolId == schoolId) c,
    ];
    if (schools.isEmpty || inSchool.isEmpty) {
      return Text(
        '本校暂无可选班级（请先绑定学校，或联系学校管理员建立班级）。',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }
    final selectedSchool = schools.any((s) => s.id == schoolId)
        ? schoolId
        : null;
    final selectedClass = inSchool.any((c) => c.id == classId) ? classId : null;
    final schoolName = schools
        .where((s) => s.id == selectedSchool)
        .map((s) => s.name)
        .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (schools.length > 1)
          DropdownButtonFormField<String>(
            key: ValueKey('paper-school-${selectedSchool ?? ''}'),
            initialValue: selectedSchool,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: '学校',
              prefixIcon: Icon(Icons.account_balance_outlined),
            ),
            items: [
              for (final s in schools)
                DropdownMenuItem(
                  value: s.id,
                  child: Text(
                    s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) {
              if (v != null) onSchoolChanged(v);
            },
          )
        else
          InputDecorator(
            decoration: const InputDecoration(
              labelText: '学校',
              prefixIcon: Icon(Icons.account_balance_outlined),
            ),
            child: Text(
              schoolName ?? '本校',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        SizedBox(height: AppMetrics.gapSm.r),
        DropdownButtonFormField<String>(
          key: ValueKey('paper-class-${selectedClass ?? ''}'),
          initialValue: selectedClass,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: '班级',
            prefixIcon: Icon(Icons.groups_outlined),
          ),
          hint: const Text('请选择班级'),
          items: [
            for (final c in inSchool)
              DropdownMenuItem(
                value: c.id,
                child: Text(
                  c.isActive ? c.name : '${c.name}（已停用）',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) {
            if (v != null) onClassChanged(v);
          },
        ),
      ],
    );
  }
}
