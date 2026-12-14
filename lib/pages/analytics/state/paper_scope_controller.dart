// 试卷成绩榜 / 试题分析的班级级联选择状态（页面私有）。
//
// 学生不需要选班（scope=class 由服务端夹到自己班），完全不访问网络；
// 教师 / 管理员才加载选项：
//   · 教师（非管理员）：学校固定为档案学校，班级 = 本校全部班级（0173 不再按专业限制）；
//   · 系统管理员：学校可选（全部有班级的学校），班级跟着学校切换。
// 默认班优先选「本卷有作答的班」（paper_class_attempt_counts），否则第一个启用班。

import 'package:flutter/foundation.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';

class PaperScopeController extends ChangeNotifier {
  PaperScopeController({
    required this.analytics,
    required this.users,
    required this.profile,
  });

  final AnalyticsRepository analytics;
  final UserRepository users;
  final Profile profile;

  bool get isStaff => profile.isTeacher;
  bool get isAdmin => profile.isAdmin;

  bool loading = false;
  List<School> schools = const [];
  List<SchoolClass> classes = const [];
  String? schoolId;
  String? classId;

  Map<String, int> _attempts = const {};
  bool _disposed = false;

  List<SchoolClass> get classesInSchool => [
    for (final c in classes)
      if (c.schoolId == schoolId) c,
  ];

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// 加载学校/班级并选好默认值。学生直接返回（不访问网络）。
  Future<void> load({required String paperId}) async {
    if (!isStaff) return;
    if (!isAdmin && profile.schoolId == null) return;
    loading = true;
    notifyListeners();
    try {
      final allSchools = await users.fetchSchools(onlyActive: false);
      final allClasses = await users.fetchClasses(
        schoolId: isAdmin ? null : profile.schoolId,
      );
      _attempts = await analytics.fetchClassAttemptCounts(paperId: paperId);
      schools = isAdmin
          ? [
              for (final s in allSchools)
                if (allClasses.any((c) => c.schoolId == s.id)) s,
            ]
          : [
              for (final s in allSchools)
                if (s.id == profile.schoolId) s,
            ];
      classes = allClasses;
      final best = _bestByAttempts(allClasses);
      schoolId = isAdmin
          ? (best?.schoolId ??
                _schoolWith(profile.schoolId) ??
                _firstWithClasses())
          : (profile.schoolId ?? _firstWithClasses());
      classId = best != null && best.schoolId == schoolId
          ? best.id
          : _defaultClass(schoolId);
    } catch (error) {
      debugPrint('班级选项加载失败：$error');
      schools = const [];
      classes = const [];
      schoolId = null;
      classId = null;
    }
    loading = false;
    notifyListeners();
  }

  void selectSchool(String id) {
    if (schoolId == id) return;
    schoolId = id;
    classId = _defaultClass(id);
    notifyListeners();
  }

  void selectClass(String id) {
    if (classId == id) return;
    classId = id;
    notifyListeners();
  }

  String? _schoolWith(String? id) =>
      id != null && schools.any((s) => s.id == id) ? id : null;

  String? _firstWithClasses() {
    for (final s in schools) {
      if (classes.any((c) => c.schoolId == s.id)) return s.id;
    }
    return schools.isEmpty ? null : schools.first.id;
  }

  SchoolClass? _bestByAttempts(List<SchoolClass> list) {
    SchoolClass? best;
    var bestN = 0;
    for (final c in list) {
      final n = _attempts[c.id] ?? 0;
      if (n > bestN) {
        bestN = n;
        best = c;
      }
    }
    return best;
  }

  String? _defaultClass(String? sid) {
    if (sid == null) return null;
    final list = [
      for (final c in classes)
        if (c.schoolId == sid) c,
    ];
    if (list.isEmpty) return null;
    final active = [
      for (final c in list)
        if (c.isActive) c,
    ];
    final pool = active.isEmpty ? list : active;
    SchoolClass? best;
    var bestN = 0;
    for (final c in pool) {
      final n = _attempts[c.id] ?? 0;
      if (n > bestN) {
        bestN = n;
        best = c;
      }
    }
    return (best ?? pool.first).id;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
