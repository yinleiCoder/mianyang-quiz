// 学习画像详情页的页面私有状态机。
//
// 三件事：加载我的画像、加载同班同学名册、按人加载同学画像并缓存。
// 照 insight_controller 的写法：load-id 丢弃过期响应（快速切换同学时先发后回）。
//
// **同学画像按需单人取、不预取全班**：六轴里的掌握力要跑 BKT，单人约 0.5~1 秒；
// 一次算 40 人会让页面像卡死。已看过的同学进 _cache，来回切不重复请求。

import 'package:flutter/foundation.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';

/// 画像看谁：自己 / 班级（选一位同学对比）。
enum ProfileScope { mine, classScope }

class LearningProfileController extends ChangeNotifier {
  LearningProfileController({
    required this._learning,
    required this.myUserId,
    required this.classId,
  });

  final LearningRepository _learning;

  final String myUserId;
  final String? classId;

  ProfileScope scope = ProfileScope.mine;
  AsyncValue<LearningProfile> mine = const AsyncLoading();
  AsyncValue<List<Classmate>> classmatesState =
      const AsyncData<List<Classmate>>([]);
  String? selectedClassmateId;
  AsyncValue<LearningProfile>? other;

  final Map<String, LearningProfile> _cache = {};
  int _mineLoadId = 0;
  int _otherLoadId = 0;
  bool _disposed = false;

  bool get hasClass => (classId ?? '').isNotEmpty;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> loadMine() async {
    final loadId = ++_mineLoadId;
    mine = const AsyncLoading();
    notifyListeners();
    try {
      final profile = await _learning.fetchLearningProfile();
      if (loadId != _mineLoadId) return;
      mine = AsyncData(profile);
    } catch (error) {
      if (loadId != _mineLoadId) return;
      mine = AsyncFailure(mapError(error));
    }
    notifyListeners();
  }

  Future<void> loadClassmates() async {
    if (!hasClass) return;
    classmatesState = const AsyncLoading();
    notifyListeners();
    try {
      final list = await _learning.fetchClassmates(classId!);
      final others = list.where((mate) => mate.userId != myUserId).toList();
      classmatesState = AsyncData(others);
    } catch (error) {
      classmatesState = AsyncFailure(mapError(error));
    }
    notifyListeners();
  }

  void selectScope(ProfileScope value) {
    if (!hasClass || scope == value) return;
    scope = value;
    // 第一次切到「班级」时取名册；已加载过（非空）就不再重发。
    final loaded = classmatesState.valueOrNull;
    if (value == ProfileScope.classScope && (loaded == null || loaded.isEmpty)) {
      loadClassmates();
    }
    notifyListeners();
  }

  void selectClassmate(String? id) {
    if (selectedClassmateId == id) return;
    selectedClassmateId = id;
    if (id == null) {
      other = null;
      notifyListeners();
      return;
    }
    final cached = _cache[id];
    if (cached != null) {
      other = AsyncData(cached);
      notifyListeners();
      return;
    }
    _loadOther(id);
  }

  Future<void> retryOther() async {
    final id = selectedClassmateId;
    if (id == null) return;
    _cache.remove(id);
    await _loadOther(id);
  }

  Future<void> _loadOther(String id) async {
    final loadId = ++_otherLoadId;
    other = const AsyncLoading();
    notifyListeners();
    try {
      final profile = await _learning.fetchLearningProfile(studentId: id);
      if (loadId != _otherLoadId || selectedClassmateId != id) return;
      _cache[id] = profile;
      other = AsyncData(profile);
    } catch (error) {
      if (loadId != _otherLoadId || selectedClassmateId != id) return;
      other = AsyncFailure(mapError(error));
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
