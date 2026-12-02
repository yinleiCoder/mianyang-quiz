// 题库分页数设置半屏（1~50 道，默认 10）。
//
// 2026-12-02 新增；当天按用户口径从「10 / 20 / 30 / 50 四档」改成**任意 1~50**
// （用户要按 1 递增，上限 50）。所以这里是可输入的数字框 + 加减按钮，不是胶囊选项。
//
// **改动即时生效**（输入合法数字立刻写、加减按钮立刻写），没有「保存」按钮：
// 这是本机偏好，改完就记住。题库页监听到变化会**回到第一页**重新取数
// （原来第 2 页的那批题在换了每页题数之后已经不对应了）。

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:provider/provider.dart';

/// 打开半屏。外部只需要这一句，Sheet 本体是私有的。
Future<void> showBankPageSizeSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const _BankPageSizeSheet(),
    );

class _BankPageSizeSheet extends StatefulWidget {
  const _BankPageSizeSheet();

  @override
  State<_BankPageSizeSheet> createState() => _BankPageSizeSheetState();
}

class _BankPageSizeSheetState extends State<_BankPageSizeSheet> {
  late final BankPrefsStore _store;
  late final TextEditingController _controller;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _store = context.read<BankPrefsStore>();
    _controller = TextEditingController(text: '${_store.pageSize}');
    _focus.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// 失焦时把输入框里的内容归一：清空/非数字恢复当前值，越界收回 1~50。
  void _onFocusChanged() {
    if (!_focus.hasFocus) _normalize();
  }

  /// 每敲一个合法数字就落库（"即时生效"）；空输入时先不动，等用户敲完。
  void _onChanged(String text) {
    final parsed = int.tryParse(text);
    if (parsed == null) return;
    _store.setPageSize(
      parsed
          .clamp(BankPrefsStore.minPageSize, BankPrefsStore.maxPageSize)
          .toInt(),
    );
  }

  /// 把输入框恢复成"真正的值"：输入 99 会显示回 50，清空会显示回原值。
  void _normalize() {
    final parsed = int.tryParse(_controller.text);
    final size = parsed == null
        ? _store.pageSize
        : parsed
              .clamp(BankPrefsStore.minPageSize, BankPrefsStore.maxPageSize)
              .toInt();
    _store.setPageSize(size);
    _syncText(size);
  }

  void _bump(int delta) {
    final next = (_store.pageSize + delta)
        .clamp(BankPrefsStore.minPageSize, BankPrefsStore.maxPageSize)
        .toInt();
    _store.setPageSize(next);
    _syncText(next);
  }

  void _syncText(int size) {
    final text = '$size';
    if (_controller.text == text) return;
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// 点进输入框即全选：否则在「10」后面输入 1 会变成 101。
  void _selectAll() {
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final caption = AppTextStyles.caption(context)
        .copyWith(color: theme.colorScheme.onSurfaceVariant);
    // watch：输入/加减之后按钮的可用态立刻跟上
    final pageSize = context.watch<BankPrefsStore>().pageSize;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppMetrics.gapLg.r,
          0,
          AppMetrics.gapLg.r,
          AppMetrics.gapXl.r,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('题库分页数', style: theme.textTheme.titleLarge),
            SizedBox(height: AppMetrics.gapSm.r),
            Text('题库列表每页显示多少道题（1~50）。只影响题库页，练习与考试不受影响。', style: caption),
            SizedBox(height: AppMetrics.gapLg.r),
            Row(
              children: [
                // 相邻 Tooltip 各包一层 Semantics：否则 Windows 无障碍桥会把两个
                // 语义节点 absorb 成一个（见 AGENTS.md 二·七）。
                Semantics(
                  container: true,
                  child: IconButton.filledTonal(
                    onPressed: pageSize > BankPrefsStore.minPageSize
                        ? () => _bump(-1)
                        : null,
                    tooltip: '少一道',
                    icon: const Icon(Icons.remove),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 88.r,
                          child: TextField(
                            controller: _controller,
                            focusNode: _focus,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            textAlign: TextAlign.center,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            onTap: _selectAll,
                            onChanged: _onChanged,
                            onSubmitted: (_) {
                              _normalize();
                              _focus.unfocus();
                            },
                            decoration: const InputDecoration(isDense: true),
                          ),
                        ),
                        SizedBox(width: AppMetrics.gapSm.r),
                        Text('道', style: theme.textTheme.titleMedium),
                      ],
                    ),
                  ),
                ),
                Semantics(
                  container: true,
                  child: IconButton.filledTonal(
                    onPressed: pageSize < BankPrefsStore.maxPageSize
                        ? () => _bump(1)
                        : null,
                    tooltip: '多一道',
                    icon: const Icon(Icons.add),
                  ),
                ),
              ],
            ),
            SizedBox(height: AppMetrics.gapLg.r),
            Text('改动即时生效；回到题库会从第一页重新加载。', style: caption),
          ],
        ),
      ),
    );
  }
}
