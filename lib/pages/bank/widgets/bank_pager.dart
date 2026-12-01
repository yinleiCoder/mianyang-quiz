// 题库底部翻页条：上一页 / 第 [输入框] / N 页 / 下一页。
//
// 职责：当前页**可以直接输入页码跳转**（不必一页页点），并把「首页禁用上一页、
// 末页禁用下一页」表达清楚——禁用的表现就是按钮变灰，不用点一下才知道到底了。
// 不负责：翻页后的取数（页面给的 onGoToPage），也不决定页大小（由页面的 pageSize 算页数）。
//
// 窄屏降级：中间多了一个输入框之后，「上一页 + 第 _ / N 页 + 下一页」按 390 宽的
// 设计比例放不下（两颗文字按钮各 ~118，输入组 ~126，合计已超过内容区 350）。
// 所以宽度不足时把两颗文字按钮换成图标按钮（tooltip 保留），宽屏（桌面）仍用文字按钮。

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class BankPager extends StatefulWidget {
  const BankPager({
    super.key,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.onGoToPage,
  });

  /// 当前页，从 1 开始。
  final int page;

  final int pageSize;

  /// 满足条件的总条数（服务端返回的 count）。
  final int total;

  /// 翻到第几页（上一页/下一页/输入跳转都走它，边界已由本组件钳好）。
  final ValueChanged<int> onGoToPage;

  @override
  State<BankPager> createState() => _BankPagerState();
}

class _BankPagerState extends State<BankPager> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.page}',
  );

  int get _pageCount => widget.total == 0
      ? 1
      : (widget.total + widget.pageSize - 1) ~/ widget.pageSize;

  @override
  void didUpdateWidget(covariant BankPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 翻页/换筛选后页面会重建分页条：输入框始终显示"现在的页"
    if (oldWidget.page != widget.page) _syncText();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 把输入框恢复成 [page]（缺省为当前页）。
  void _syncText([int? page]) {
    final text = '${page ?? widget.page}';
    if (_controller.text == text) return;
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _submit(String raw) {
    // 空输入不跳，恢复显示当前页
    final parsed = int.tryParse(raw);
    if (parsed == null) {
      _syncText();
      return;
    }
    final target = parsed.clamp(1, _pageCount).toInt();
    _syncText(target);
    FocusScope.of(context).unfocus();
    if (target != widget.page) widget.onGoToPage(target);
  }

  /// 点进输入框即全选：否则在「3」后面输入 8 会变成 38。
  void _selectAll() {
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  Widget _navButton({required bool prev, required bool narrow}) {
    final enabled = prev ? widget.page > 1 : widget.page < _pageCount;
    final callback = enabled
        ? () => widget.onGoToPage(prev ? widget.page - 1 : widget.page + 1)
        : null;
    if (narrow) {
      return IconButton(
        onPressed: callback,
        icon: Icon(
          prev ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
          size: 24.r,
        ),
        tooltip: prev ? '上一页' : '下一页',
      );
    }
    return DuoButton(
      label: prev ? '上一页' : '下一页',
      icon: prev ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
      variant: DuoButtonVariant.outline,
      expand: false,
      compact: true,
      onPressed: callback,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final caption = AppTextStyles.caption(
      context,
    ).copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppMetrics.gapMd.r),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 文字按钮 + 输入组的自然宽度在设计比例下约 365，内容区只有 350；
          // 400 以上的内容宽度（桌面）才放得下文字按钮
          final narrow = constraints.maxWidth < 400.r;

          return Row(
            children: [
              _navButton(prev: true, narrow: narrow),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('第', style: caption),
                        SizedBox(width: AppMetrics.gapSm.r),
                        SizedBox(
                          width: 56.r,
                          child: TextField(
                            controller: _controller,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            textAlign: TextAlign.center,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                            onTap: _selectAll,
                            onSubmitted: _submit,
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: AppMetrics.gapXs.r,
                                vertical: AppMetrics.gapSm.r,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: AppMetrics.gapSm.r),
                        Text('/ $_pageCount 页', style: caption),
                      ],
                    ),
                  ),
                ),
              ),
              _navButton(prev: false, narrow: narrow),
            ],
          );
        },
      ),
    );
  }
}
