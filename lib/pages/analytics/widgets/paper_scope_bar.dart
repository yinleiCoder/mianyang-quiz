// 成绩榜 / 试题分析顶部的范围切换条 + 教师班级级联选择。
//
// 放在 AsyncView 之外（页面头部）：加载失败时也能切档/换班，
// 不会像此前那样错误态把范围条一起吞掉、教师卡在 22023 无法操作。
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class PaperScopeBar extends StatelessWidget {
  const PaperScopeBar({
    super.key,
    required this.scopes,
    required this.scope,
    required this.onScopeChanged,
    this.picker,
  });

  final List<LeaderboardScopeKey> scopes;
  final LeaderboardScopeKey scope;
  final ValueChanged<LeaderboardScopeKey> onScopeChanged;

  /// 教师/管理员在「全班」档下的学校→班级级联选择；学生或不要求选班时为 null。
  final Widget? picker;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FilterChipGroup<LeaderboardScopeKey>(
          items: scopes,
          labelOf: (k) => k.label,
          selectedOf: (k) => k == scope,
          onToggle: onScopeChanged,
        ),
        if (picker != null) ...[SizedBox(height: AppMetrics.gapMd.r), picker!],
      ],
    );
  }
}
