// 题目评论（public.question_comments，迁移 0155）。
//
// 手写 DTO，不用 freezed：字段少、只读，客户端只需要 fromJson 与点赞状态的
// copyWith（与 question_report_message.dart 同一取舍）。
//
// 评论挂在**题目**上，不区分卷面版本；服务端已把已注销作者的名字兜成「已注销用户」，
// 这里再兜一层是防旧数据/半字段（列表渲染不该因为一个空名字而崩）。

class QuestionComment {
  const QuestionComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorAvatarUrl,
    required this.body,
    required this.likeCount,
    required this.likedByMe,
    required this.createdAt,
  });

  /// 与服务端 CHECK 一致：发布时 trim 后 1~500 字。
  static const int maxBodyLength = 500;

  final String id;

  /// 发评人 uid。null = 账号已注销（外键 set null）。
  final String? authorId;

  /// 展示名。服务端 coalesce 过；这里再兜「已注销用户」。
  final String authorName;

  /// 头像 key 或完整 URL；null 时 UserAvatar 用姓名首字。
  final String? authorAvatarUrl;

  final String body;
  final int likeCount;
  final bool likedByMe;
  final DateTime? createdAt;

  /// 姓名首字（UserAvatar 的占位字）。
  String get initial => authorName.isEmpty ? '?' : authorName.substring(0, 1);

  factory QuestionComment.fromJson(Map<String, dynamic> json) {
    final name = (json['author_name'] as String?)?.trim() ?? '';
    return QuestionComment(
      id: json['id'] as String,
      authorId: json['author_id'] as String?,
      authorName: name.isEmpty ? '已注销用户' : name,
      authorAvatarUrl: json['author_avatar_url'] as String?,
      body: (json['body'] as String?) ?? '',
      likeCount: (json['like_count'] as num?)?.toInt() ?? 0,
      likedByMe: (json['liked_by_me'] as bool?) ?? false,
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? ''),
    );
  }

  QuestionComment copyWith({int? likeCount, bool? likedByMe}) => QuestionComment(
    id: id,
    authorId: authorId,
    authorName: authorName,
    authorAvatarUrl: authorAvatarUrl,
    body: body,
    likeCount: likeCount ?? this.likeCount,
    likedByMe: likedByMe ?? this.likedByMe,
    createdAt: createdAt,
  );
}
