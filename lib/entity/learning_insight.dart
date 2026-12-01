// 学情洞察（0152 的 my_bkt_insight 返回）。
//
// 与 BktProfile 的区别：题目总数按所选节点的**子树**统计（0075 允许题目挂任意层级），
// 并给出所选节点的子节点分桶。页面只消费掌握度/分桶/薄弱知识点，趋势留给网页端。
//
// 子节点与知识点模型分别拆到 insight_node.dart / insight_tag.dart（架构检查限 3 个 public class）。

import 'package:mianyang_quiz/entity/insight_node.dart';
import 'package:mianyang_quiz/entity/insight_tag.dart';

class LearningInsight {
  const LearningInsight({
    required this.scope,
    required this.overall,
    required this.children,
    required this.weakNodes,
    required this.tags,
    required this.caveats,
  });

  final InsightScope scope;
  final InsightOverall overall;
  final List<InsightNode> children;
  final List<InsightNode> weakNodes;
  final List<InsightTag> tags;
  final List<String> caveats;

  factory LearningInsight.fromJson(Map<String, dynamic> json) {
    final scope = (json['scope'] as Map?)?.cast<String, dynamic>() ?? const {};
    final overall = (json['overall'] as Map?)?.cast<String, dynamic>() ?? const {};
    return LearningInsight(
      scope: InsightScope.fromJson(scope),
      overall: InsightOverall.fromJson(overall),
      children: _nodes(json['children']),
      weakNodes: _nodes(json['weak_nodes']),
      tags: (json['tags'] as List? ?? const [])
          .map((item) => InsightTag.fromJson((item as Map).cast<String, dynamic>()))
          .toList(),
      caveats: (json['caveats'] as List? ?? const [])
          .map((item) => '$item')
          .where((item) => item.isNotEmpty)
          .toList(),
    );
  }

  static List<InsightNode> _nodes(dynamic raw) =>
      (raw as List? ?? const [])
          .map((item) => InsightNode.fromJson((item as Map).cast<String, dynamic>()))
          .toList();
}

class InsightScope {
  const InsightScope({
    required this.isRoot,
    this.nodeId,
    this.nodeName,
    this.nodePath = const [],
    this.tagId,
    this.tagName,
  });

  final bool isRoot;
  final String? nodeId;
  final String? nodeName;
  final List<String> nodePath;
  final String? tagId;
  final String? tagName;

  String get label {
    if (tagName != null && tagName!.isNotEmpty) return tagName!;
    if (nodePath.isNotEmpty) return nodePath.join(' / ');
    if (nodeName != null && nodeName!.isNotEmpty) return nodeName!;
    return '全部科目';
  }

  factory InsightScope.fromJson(Map<String, dynamic> json) => InsightScope(
    isRoot: json['is_root'] == true,
    nodeId: json['node_id'] as String?,
    nodeName: json['node_name'] as String?,
    nodePath: (json['node_path'] as List? ?? const [])
        .map((item) => '$item')
        .toList(),
    tagId: json['tag_id'] as String?,
    tagName: json['tag_name'] as String?,
  );
}

class InsightOverall {
  const InsightOverall({
    this.mastery,
    required this.attempts,
    required this.attemptedItems,
    required this.totalItems,
    this.coverage,
    required this.insufficient,
  });

  final double? mastery;
  final int attempts;
  final int attemptedItems;
  final int totalItems;
  final double? coverage;
  final bool insufficient;

  factory InsightOverall.fromJson(Map<String, dynamic> json) => InsightOverall(
    mastery: _toDouble(json['mastery']),
    attempts: _toInt(json['attempts']),
    attemptedItems: _toInt(json['attempted_items']),
    totalItems: _toInt(json['total_items']),
    coverage: _toDouble(json['coverage']),
    insufficient: json['insufficient'] == true,
  );
}

double? _toDouble(dynamic value) => value is num ? value.toDouble() : null;

int _toInt(dynamic value) => value is num ? value.toInt() : 0;
