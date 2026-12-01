// 学情洞察页的页面私有状态机。
//
// 只做三件事：加载科目树/标签、维护当前筛选、调用 my_bkt_insight。
// 用 load-id 丢弃过期响应（用户快速切换科目时，先发的请求可能后回）。

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';

class InsightController extends ChangeNotifier {
  InsightController({required this._subjects, required this._learning});

  final SubjectRepository _subjects;
  final LearningRepository _learning;

  List<SubjectNode> nodes = const [];
  List<QuestionTag> tags = const [];
  String? nodeId;
  String? tagId;

  AsyncValue<LearningInsight> state = const AsyncLoading();
  int _loadId = 0;
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> load() async {
    // 参考数据只是筛选选项，与 insight 并行取——它不该挡第一屏（BKT 一次 0.4–2s）。
    unawaited(_loadReferences());
    await reload();
  }

  Future<void> _loadReferences() async {
    try {
      // 两条参考数据互不依赖，并行取；失败不挡 insight（只是少了筛选选项）。
      final results = await Future.wait<Object>([
        _subjects.fetchNodes(),
        _subjects.fetchTags(),
      ]);
      nodes = results[0] as List<SubjectNode>;
      tags = results[1] as List<QuestionTag>;
    } catch (error) {
      debugPrint('学情洞察参考数据加载失败：$error');
      nodes = const [];
      tags = const [];
    }
    // 参考数据晚于 insight 到达：通知一次让筛选面板补上新选项。
    notifyListeners();
  }

  void selectNode(String? value) {
    if (nodeId == value) return;
    nodeId = value;
    // 改了科目后，原来选的知识点可能不属于这个学科；服务端会按 AND 处理，
    // 这里不强行清空（用户可能想保留），但结果会如实变成 0——界面有说明。
    reload();
  }

  void selectTag(String? value) {
    if (tagId == value) return;
    tagId = value;
    reload();
  }

  Future<void> reload() async {
    final loadId = ++_loadId;
    state = const AsyncLoading();
    notifyListeners();
    try {
      final insight = await _learning.fetchInsight(
        nodeId: nodeId,
        tagId: tagId,
      );
      if (loadId != _loadId) return;
      state = AsyncData(insight);
    } catch (error) {
      if (loadId != _loadId) return;
      state = AsyncFailure(mapError(error));
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
