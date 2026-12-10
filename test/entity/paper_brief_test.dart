// 组卷库一行的 JSON 契约（0163 加 kind）。
//
// 试考库与试卷库共用 PaperBrief：kind 缺省必须是 formal，否则老库/老接口回来的行
// 会被当成试考，列表上多出一枚「试考」徽标。

import 'package:flutter_test/flutter_test.dart';
import 'package:mianyang_quiz/entity/entity.dart';

void main() {
  test('kind 缺省为 formal', () {
    final paper = PaperBrief.fromJson({
      'version_id': 'v1',
      'paper_id': 'p1',
      'title': '计算机类模拟卷',
    });
    expect(paper.kind, 'formal');
  });

  test('kind=trial 原样保留', () {
    final paper = PaperBrief.fromJson({
      'version_id': 'v2',
      'paper_id': 'p2',
      'title': 'Access 随堂小测',
      'kind': 'trial',
    });
    expect(paper.kind, 'trial');
  });
}
