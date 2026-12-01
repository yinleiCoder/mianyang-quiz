// 快捷键指南：顶部搜索 + 推荐 + 分组列表（样式参考 Windows 的「快捷键指南」）。
//
// 数据在 values/shortcut_catalog.dart，本页只负责过滤与排版。
// 搜索口径：动作名、键位、说明三处任一包含关键词即命中；键位里的 `+` 先去掉，
// 所以搜 `ctrlz` 也能找到 Ctrl+Z。
//
// 为什么是独立整页而不是设置页里嵌一段：参考软件就是一整页，而且键盘用户
// 需要搜索——快捷键表一旦变长，嵌在设置页里会淹掉其它设置项。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/settings/widgets/shortcut_row.dart';

class ShortcutsPage extends StatefulWidget {
  const ShortcutsPage({super.key});

  @override
  State<ShortcutsPage> createState() => _ShortcutsPageState();
}

class _ShortcutsPageState extends State<ShortcutsPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) => setState(() => _query = value);

  void _clearSearch() {
    _search.clear();
    _onQueryChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final muted = AppTextStyles.caption(context)
        .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    return Scaffold(
      appBar: AppBar(title: const Text('快捷键指南')),
      body: SafeArea(
        child: MaxWidthBox(
          child: ListView(
            padding: EdgeInsets.all(AppMetrics.pagePadding.r),
            children: [
              TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: _onQueryChanged,
                decoration: InputDecoration(
                  hintText: '搜索快捷方式',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '清除搜索',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: _clearSearch,
                        ),
                ),
              ),
              SizedBox(height: AppMetrics.gapXl.r),
              if (query.isEmpty) ..._browse() else ..._results(query),
              SizedBox(height: AppMetrics.gapXl.r),
              Text('连接键盘时可用。考试页只有翻题快捷键，交卷要点按钮。', style: muted),
            ],
          ),
        ),
      ),
    );
  }

  /// 没搜索时的完整目录：推荐区 + 四个分组。
  List<Widget> _browse() => [
    const SectionHeader(title: '推荐的快捷键'),
    GroupedListCard(
      children: [
        for (final entry in shortcutRecommended) ShortcutRow(entry: entry),
      ],
    ),
    for (final group in shortcutGuideGroups) ...[
      SizedBox(height: AppMetrics.gapXl.r),
      SectionHeader(title: group.title),
      GroupedListCard(
        children: [
          for (final entry in group.entries) ShortcutRow(entry: entry),
        ],
      ),
    ],
  ];

  /// 搜索结果：只搜下面的分组（推荐区与分组重复，重复列出会让人以为有两条）。
  List<Widget> _results(String query) {
    final matches = _searchEntries(query);
    return [
      SectionHeader(title: '搜索结果', subtitle: '共 ${matches.length} 条'),
      if (matches.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppMetrics.gapLg),
          child: EmptyState(
            icon: Icons.keyboard_outlined,
            title: '没有匹配的快捷方式',
            message: '换个关键词试试，比如「撤销」或「Ctrl」。',
          ),
        )
      else
        GroupedListCard(
          children: [for (final entry in matches) ShortcutRow(entry: entry)],
        ),
    ];
  }

  List<ShortcutEntry> _searchEntries(String query) {
    final needle = _compact(query);
    return [
      for (final group in shortcutGuideGroups)
        for (final entry in group.entries)
          if (_matches(entry, query, needle)) entry,
    ];
  }

  /// 键位里的 `+` 与空格不参与匹配：`Ctrl+Z` 与 `ctrlz` 视为同一个词。
  String _compact(String value) =>
      value.toLowerCase().replaceAll('+', '').replaceAll(' ', '');

  bool _matches(ShortcutEntry entry, String query, String needle) {
    if (entry.label.toLowerCase().contains(query)) return true;
    if ((entry.note ?? '').toLowerCase().contains(query)) return true;
    return _compact(entry.keys).contains(needle);
  }
}
