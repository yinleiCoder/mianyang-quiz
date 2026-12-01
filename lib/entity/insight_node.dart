// 学情洞察的子节点分桶（0152 my_bkt_insight / 0153 class_bkt_insight）。
//
// 从 learning_insight.dart 拆出来：架构检查限制每个文件最多 3 个 public class。

class InsightNode {
  const InsightNode({
    required this.nodeId,
    required this.nodeName,
    this.kind,
    this.mastery,
    required this.attempts,
    required this.attemptedItems,
    required this.totalItems,
    this.coverage,
    required this.insufficient,
  });

  final String nodeId;
  final String nodeName;
  final String? kind;
  final double? mastery;
  final int attempts;
  final int attemptedItems;
  final int totalItems;
  final double? coverage;
  final bool insufficient;

  factory InsightNode.fromJson(Map<String, dynamic> json) => InsightNode(
    nodeId: '${json['node_id'] ?? ''}',
    nodeName: '${json['node_name'] ?? ''}',
    kind: json['kind'] as String?,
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
