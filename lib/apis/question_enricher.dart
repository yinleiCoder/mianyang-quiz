// 题库行的「装配」：把 PostgREST 返回的版本行摊平成 QuestionBrief，
// 并补齐它自己没有的展示字段（科目路径、题源学校名、标签）。
//
// 单独成一层的原因：列表（一页 10 行）与详情（1 行）用的是同一套补齐逻辑，
// 而补齐需要额外的两次小查询。放在这里两处共用，口径不会漂移——
// 否则很容易出现"列表里有标签、详情里没有"这类不一致。
//
// 输入行必须是列表查询的形状：版本列 + 内嵌的 question 对象。

import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/subject_repository.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class QuestionEnricher {
  const QuestionEnricher(this._client);

  final SupabaseClient _client;

  /// 输入行**必须已经嵌入** `version_tags(tag_name)` 与
  /// `question:...(... school:schools(name))`（见 question_repository 的查询）。
  ///
  /// [nodes] 通常由调用方（题库页/组卷页）已经取过并传入，避免每次列表请求都重拉科目树。
  Future<List<QuestionBrief>> enrich(
    List<Map<String, dynamic>> versions, {
    List<SubjectNode>? nodes,
  }) async {
    if (versions.isEmpty) return const [];

    // 标签与学校名随主查询一起回来（PostgREST 内嵌），不再为本页各打一次小查询：
    // 列表每页从「主查询 + 3 个补齐查询」降到「主查询（+ 缓存的科目树）」。
    final nodeList = nodes ?? await SubjectRepository(_client).fetchNodes();
    final pathOf = buildNodeIndex(nodeList);

    return versions.map((version) {
      final question = Map<String, dynamic>.from(version['question'] as Map);
      final content = QuestionContent.fromJson(
        Map<String, dynamic>.from(version['content'] as Map? ?? const {}),
      );
      final nodeId = question['course_node_id'] as String?;
      return QuestionBrief(
        questionId: question['id'] as String,
        versionId: version['id'] as String,
        qtype: version['qtype'] as String,
        difficulty: version['difficulty'] as int?,
        courseNodeId: nodeId,
        schoolId: question['school_id'] as String?,
        stemText: content.stemText,
        versionNo: version['version_no'] as int?,
        publishedAt: DateTime.tryParse('${version['published_at']}'),
        tags: _embeddedTags(version),
        nodePath: pathOf(nodeId),
        schoolName: _embeddedSchoolName(question),
      );
    }).toList();
  }

  /// 标签是多对多，且**存的是打标时的名称快照**（tag_name），
  /// 所以取内嵌的 tag_name 而不是去 join tags 表——历史版本要显示当时的名字。
  List<String> _embeddedTags(Map<String, dynamic> version) {
    final raw = version['version_tags'];
    if (raw is! List) return const [];
    return [
      for (final tag in raw)
        if (tag is Map && tag['tag_name'] is String)
          tag['tag_name'] as String,
    ];
  }

  String _embeddedSchoolName(Map<String, dynamic> question) {
    final school = question['school'];
    if (school is Map && school['name'] is String) {
      return school['name'] as String;
    }
    return '';
  }
}
