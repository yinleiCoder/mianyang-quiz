// 快捷键指南的内容表：分组、每条动作与对应的键位提示。
//
// 键位一律引用 AppShortcuts 的 *Hint（按钮 tooltip 用的也是它们），所以改键位时
// 指南、tooltip 与真实绑定一起变，不会出现"指南写着旧键"。
//
// 这里只放数据（字符串），排版与搜索在 pages/settings/shortcuts_page.dart。

import 'app_shortcuts.dart';

/// 指南的一行：动作 + 键位（`+` 分隔）+ 可选说明。
typedef ShortcutEntry = ({String label, String keys, String? note});

/// 指南的一组。
typedef ShortcutGroup = ({String title, List<ShortcutEntry> entries});

/// 推荐区：最常用的三条，固定显示在搜索框下方。
///
/// 与下面分组里的条目**刻意重复**（参考软件的「推荐的快捷键」也这样）：
/// 人先看到的是"我马上会用到哪几个键"，而不是完整的键位表。
const List<ShortcutEntry> shortcutRecommended = [
  (label: '开始一次练习', keys: AppShortcuts.startPracticeHint, note: '主界面任意位置'),
  (label: '参加考试', keys: AppShortcuts.takeExamHint, note: '主界面任意位置'),
  (label: '作答 / 继续', keys: AppShortcuts.submitAnswerHint, note: '练习页；判定后同一键继续'),
];

/// 全部分组。顺序就是指南页从上到下的顺序。
const List<ShortcutGroup> shortcutGuideGroups = [
  (
    title: '通用',
    entries: [
      (label: '开始一次练习', keys: AppShortcuts.startPracticeHint, note: null),
      (label: '参加考试', keys: AppShortcuts.takeExamHint, note: null),
    ],
  ),
  (
    title: '刷题与考试',
    entries: [
      (label: '上一题', keys: AppShortcuts.previousQuestionHint, note: null),
      (label: '下一题', keys: AppShortcuts.nextQuestionHint, note: null),
      (
        label: '作答 / 继续',
        keys: AppShortcuts.submitAnswerHint,
        note: '作答前按 Enter 等于点「作答」，判定后再按等于「继续」',
      ),
    ],
  ),
  (
    title: '草稿纸',
    entries: [
      (label: '关闭草稿纸', keys: AppShortcuts.closeScratchHint, note: null),
      (label: '撤销', keys: AppShortcuts.undoScratchHint, note: null),
      (label: '重做', keys: AppShortcuts.redoScratchHint, note: null),
      (label: '清空', keys: AppShortcuts.clearScratchHint, note: '整张清空，不可撤销'),
    ],
  ),
];
