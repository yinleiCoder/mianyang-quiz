// 同班同学（学习画像对比用）。
//
// 名册来自 profiles（RLS 是 select_any_auth，学生之间读得到姓名与班级），
// 六轴数据仍要按人调用 classmate_learning_profile（0154）逐人取——
// 一次算一个班很慢（单人 0.5~1 秒），所以这里只有 id 与姓名。

class Classmate {
  const Classmate({required this.userId, required this.name});

  final String userId;
  final String name;

  factory Classmate.fromJson(Map<String, dynamic> json) {
    return Classmate(
      userId: '${json['user_id'] ?? ''}',
      name: '${json['name'] ?? ''}'.trim(),
    );
  }

  /// 下拉菜单的显示名：姓名为空时退回「未命名同学」，不显示 uuid。
  String get displayName => name.isEmpty ? '未命名同学' : name;
}
