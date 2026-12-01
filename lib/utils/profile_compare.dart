// 学习画像的逐轴对比（我 vs 同学）。
//
// 纯 Dart，无 Flutter 依赖，可独立单测。
//
// **按 axis.key 匹配，不按数组下标**：两端轴顺序目前由服务端保证，
// 但下标匹配在「某一边少一轴」时会把 A 的分静默挂到 B 的轴上，画出来的
// 差值全错却没有任何报错。key 是服务端稳定契约（mastery/accuracy/...）。

import 'package:mianyang_quiz/entity/entity.dart';

class ProfileAxisDelta {
  const ProfileAxisDelta({
    required this.key,
    required this.label,
    this.mine,
    this.other,
  });

  final String key;
  final String label;
  final double? mine;
  final double? other;

  /// 我的分数 − 同学分数；任一侧为 null（样本不足）时为 null，界面显示「—」。
  double? get delta {
    final a = mine;
    final b = other;
    if (a == null || b == null) return null;
    return a - b;
  }
}

List<ProfileAxisDelta> compareProfileAxes(
  List<LearningProfileAxis> mine,
  List<LearningProfileAxis> other,
) {
  final mineByKey = {for (final axis in mine) axis.key: axis};
  final otherByKey = {for (final axis in other) axis.key: axis};
  final keys = <String>[
    ...mine.map((axis) => axis.key),
    ...other
        .map((axis) => axis.key)
        .where((key) => !mineByKey.containsKey(key)),
  ];

  return [
    for (final key in keys)
      ProfileAxisDelta(
        key: key,
        label: mineByKey[key]?.label ?? otherByKey[key]?.label ?? key,
        mine: mineByKey[key]?.score,
        other: otherByKey[key]?.score,
      ),
  ];
}

/// 两人都有分的轴里，我领先/落后/持平的项数。
class ProfileComparisonSummary {
  const ProfileComparisonSummary({
    required this.ahead,
    required this.behind,
    required this.tied,
  });

  final int ahead;
  final int behind;
  final int tied;

  int get comparable => ahead + behind + tied;
}

ProfileComparisonSummary summarizeProfileComparison(
  List<ProfileAxisDelta> deltas,
) {
  var ahead = 0;
  var behind = 0;
  var tied = 0;
  for (final delta in deltas) {
    final value = delta.delta;
    if (value == null) continue;
    if (value > 0) {
      ahead++;
    } else if (value < 0) {
      behind++;
    } else {
      tied++;
    }
  }
  return ProfileComparisonSummary(ahead: ahead, behind: behind, tied: tied);
}
