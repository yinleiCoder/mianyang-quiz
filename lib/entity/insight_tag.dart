// 学情洞察的知识点掌握度（0152 / 0153 的 tags[]）。
//
// 从 learning_insight.dart 拆出来：架构检查限制每个文件最多 3 个 public class。

class InsightTag {
  const InsightTag({
    required this.tagId,
    required this.tagName,
    this.mastery,
    required this.attempts,
    required this.items,
    required this.insufficient,
  });

  final String tagId;
  final String tagName;
  final double? mastery;
  final int attempts;
  final int items;
  final bool insufficient;

  factory InsightTag.fromJson(Map<String, dynamic> json) => InsightTag(
    tagId: '${json['tag_id'] ?? ''}',
    tagName: '${json['tag_name'] ?? ''}',
    mastery: _toDouble(json['mastery']),
    attempts: _toInt(json['attempts']),
    items: _toInt(json['items']),
    insufficient: json['insufficient'] == true,
  );
}

double? _toDouble(dynamic value) => value is num ? value.toDouble() : null;

int _toInt(dynamic value) => value is num ? value.toInt() : 0;
