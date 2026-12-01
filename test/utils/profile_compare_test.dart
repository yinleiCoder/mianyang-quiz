// 学习画像逐轴对比的纯逻辑测试。
//
// 重点钉住「按 key 匹配」：两人轴的顺序不一致时，如果实现按下标取分，
// 画出来的差值会全错却没有任何报错。
import 'package:flutter_test/flutter_test.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/profile_compare.dart';

LearningProfileAxis _axis(String key, String label, double? score) {
  return LearningProfileAxis(
    key: key,
    label: label,
    score: score,
    raw: const {},
    sample: score == null ? 0 : 20,
    sufficient: score != null,
    hint: 'hint',
  );
}

void main() {
  test('按 key 匹配，不按数组下标', () {
    final mine = [
      _axis('mastery', '掌握力', 80),
      _axis('accuracy', '准确率', 60),
    ];
    final other = [
      _axis('accuracy', '准确率', 70),
      _axis('mastery', '掌握力', 50),
    ];

    final deltas = compareProfileAxes(mine, other);

    expect(deltas.map((d) => d.key), ['mastery', 'accuracy']);
    expect(deltas[0].mine, 80);
    expect(deltas[0].other, 50);
    expect(deltas[0].delta, 30);
    expect(deltas[1].mine, 60);
    expect(deltas[1].other, 70);
    expect(deltas[1].delta, -10);
  });

  test('任一侧样本不足时差值为 null（界面显示「—」）', () {
    final mine = [_axis('mastery', '掌握力', 80), _axis('growth', '进步力', null)];
    final other = [_axis('mastery', '掌握力', null), _axis('growth', '进步力', 55)];

    final deltas = compareProfileAxes(mine, other);

    expect(deltas[0].mine, 80);
    expect(deltas[0].other, null);
    expect(deltas[0].delta, null);
    expect(deltas[1].mine, null);
    expect(deltas[1].other, 55);
    expect(deltas[1].delta, null);
  });

  test('只有一边有的轴也列出来，标签取有数据的那边', () {
    final mine = [_axis('mastery', '掌握力', 80)];
    final other = [
      _axis('mastery', '掌握力', 70),
      _axis('stability', '稳定性', 40),
    ];

    final deltas = compareProfileAxes(mine, other);

    expect(deltas.map((d) => d.key), ['mastery', 'stability']);
    expect(deltas[1].label, '稳定性');
    expect(deltas[1].mine, null);
    expect(deltas[1].delta, null);
  });

  test('summary 只统计两边都有分的轴', () {
    final deltas = [
      const ProfileAxisDelta(key: 'a', label: 'A', mine: 80, other: 70),
      const ProfileAxisDelta(key: 'b', label: 'B', mine: 60, other: 70),
      const ProfileAxisDelta(key: 'c', label: 'C', mine: 50, other: 50),
      const ProfileAxisDelta(key: 'd', label: 'D', mine: 50),
    ];

    final summary = summarizeProfileComparison(deltas);

    expect(summary.ahead, 1);
    expect(summary.behind, 1);
    expect(summary.tied, 1);
    expect(summary.comparable, 3);
  });
}
