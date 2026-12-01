// 首页签到月历：月份行（标题 + 上下翻月按钮）+ 左右滑动的 36 个月窗口。
//
// 数据按月向服务端取（my_checkin_calendar），CheckinStore 负责缓存；
// 切月时先画日期格子，数据到了再补签到标记。
//
// 2026-11-30 补：桌面端（Windows）鼠标拖不动 PageView——Flutter 默认只把
// 触控/触控笔/触控板当作拖拽设备，鼠标不在其中。所以月份行加了上下箭头，
// 不依赖触控也能翻月；触屏与触控板仍然可以左右滑。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/pages/home/widgets/checkin_month_grid.dart';
import 'package:provider/provider.dart';

class CheckinMonthPager extends StatefulWidget {
  const CheckinMonthPager({super.key});

  @override
  State<CheckinMonthPager> createState() => _CheckinMonthPagerState();
}

class _CheckinMonthPagerState extends State<CheckinMonthPager> {
  static const _monthWindow = 36;
  late final DateTime _now = DateTime.now();
  late final PageController _controller = PageController(
    initialPage: _monthWindow - 1,
  );

  /// 当前页。月份标题与箭头的可用状态都跟着它走。
  int _page = _monthWindow - 1;

  DateTime _monthAt(int page) =>
      DateTime(_now.year, _now.month - (_monthWindow - 1 - page), 1);

  @override
  void initState() {
    super.initState();
    // initState 里可以 read（不订阅）；加载完成会 notify，build 里 watch 收到。
    context.read<CheckinStore>().loadMonth(_monthAt(_monthWindow - 1));
  }

  /// 上（-1）/ 下（+1）翻一个月。第一页与最后一页各自禁用一侧。
  ///
  /// `_page` 先落位再动画：连点两次时第二次才知道该再翻一页，
  /// 否则两次都从旧页出发、只前进一页。
  void _goMonth(int delta) {
    final target = (_page + delta).clamp(0, _monthWindow - 1);
    if (target == _page) return;
    setState(() => _page = target);
    _controller.animateToPage(
      target,
      duration: AppMotion.medium,
      curve: AppMotion.standard,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<CheckinStore>();
    final month = _monthAt(_page);

    return SizedBox(
      height: 300.r,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 月历行：月份在左、翻月按钮在右。按钮保留 48 的最小触控目标，
          // 不为了紧凑把它压成不可点的小图标。
          Row(
            children: [
              Text(
                '${month.year}年${month.month}月',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              // 两颗相邻 Tooltip 各包一层 Semantics(container: true)：Windows
              // 无障碍桥会把相邻 Tooltip 的语义节点并成一个，第二个气泡变成孤儿
              //（flutter/flutter#197194）。
              Semantics(
                container: true,
                child: IconButton(
                  onPressed: _page > 0 ? () => _goMonth(-1) : null,
                  icon: Icon(Icons.keyboard_arrow_up_rounded, size: 22.r),
                  tooltip: '上个月',
                ),
              ),
              Semantics(
                container: true,
                child: IconButton(
                  onPressed: _page < _monthWindow - 1
                      ? () => _goMonth(1)
                      : null,
                  icon: Icon(Icons.keyboard_arrow_down_rounded, size: 22.r),
                  tooltip: '下个月',
                ),
              ),
            ],
          ),
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: _monthWindow,
              onPageChanged: (page) {
                setState(() => _page = page);
                store.loadMonth(_monthAt(page));
              },
              itemBuilder: (context, page) {
                final pageMonth = _monthAt(page);
                return Padding(
                  padding: EdgeInsets.only(right: AppMetrics.gapMd.r),
                  child: CheckinMonthGrid(
                    month: pageMonth,
                    calendar: store.calendarFor(pageMonth),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
