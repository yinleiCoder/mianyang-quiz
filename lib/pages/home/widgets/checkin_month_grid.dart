// 签到月历的单月网格：一~日表头 + 日期数字。
//
// 只负责画：签到日、今天。
//   · 今天：浅灰实心圆（只是"此刻"，不是成绩）+ 呼吸缩放（2026-12-02 用户要求）；
//   · 已签到：主色实心圆包住数字（比原来的 4dp 小圆点明显得多，2026-11-30 用户要求）；
//   · 两者重合时按签到画——签到是更强的信号。
// 前后月的补位日期用灰字，不参与签到判断。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/pages/home/widgets/checkin_today_circle.dart';

class CheckinMonthGrid extends StatelessWidget {
  const CheckinMonthGrid({
    super.key,
    required this.month,
    required this.calendar,
  });

  final DateTime month;

  /// 该月已加载的签到数据；null = 还在加载/加载失败（照样画出日期格子）。
  final CheckinCalendar? calendar;

  static const _weekdays = ['一', '二', '三', '四', '五', '六', '日'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final firstDay = DateTime(month.year, month.month, 1);
    // 周一 = 0，周日 = 6
    final offset = firstDay.weekday - 1;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final today = calendar?.today ?? _beijingTodayKey();
    final checked = calendar?.checkedDays ?? const <String>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 月份标题已上移到 CheckinMonthPager 的月历行，这里留一口气再画表头。
        SizedBox(height: AppMetrics.gapSm.r),
        Row(
          children: [
            for (final weekday in _weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    weekday,
                    style: AppTextStyles.caption(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: AppMetrics.gapXs.r),
        for (var week = 0; week < 6; week++)
          SizedBox(
            height: 36.r,
            child: Row(
              children: [
                for (var column = 0; column < 7; column++)
                  Expanded(
                    child: _DayCell(
                      date: DateTime(
                        month.year,
                        month.month,
                        week * 7 + column - offset + 1,
                      ),
                      inMonth: _inMonth(
                        month,
                        week * 7 + column - offset + 1,
                        daysInMonth,
                      ),
                      isToday:
                          _dateKey(
                            DateTime(
                              month.year,
                              month.month,
                              week * 7 + column - offset + 1,
                            ),
                          ) ==
                          today,
                      checked: checked.contains(
                        _dateKey(
                          DateTime(
                            month.year,
                            month.month,
                            week * 7 + column - offset + 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static bool _inMonth(DateTime month, int dayNumber, int daysInMonth) =>
      dayNumber >= 1 && dayNumber <= daysInMonth;

  static String _dateKey(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }

  /// 设备时间与北京的日界可能差几小时；签到数据本身带 today，优先用它。
  static String _beijingTodayKey() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 8));
    return _dateKey(now);
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.inMonth,
    required this.isToday,
    required this.checked,
  });

  final DateTime date;
  final bool inMonth;
  final bool isToday;
  final bool checked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dateKey = CheckinMonthGrid._dateKey(date);
    final muted = !inMonth;

    // 签到 > 今天 > 普通日期。今天的浅灰是"标记"，签到的主题色才是"成绩"。
    final Color? background = checked
        ? scheme.primary
        : isToday
        ? scheme.surfaceContainerHighest
        : null;
    final color = checked
        ? scheme.onPrimary
        : muted
        ? scheme.onSurfaceVariant.withValues(alpha: 0.35)
        : scheme.onSurface;

    final circle = Container(
      // 测试与排障都靠它定位某一天（前后月补位的日期数字会重名）
      key: ValueKey('checkin-day-$dateKey'),
      width: 28.r,
      height: 28.r,
      alignment: Alignment.center,
      decoration: background == null
          ? null
          : BoxDecoration(color: background, shape: BoxShape.circle),
      child: Text(
        '${date.day}',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: color,
          fontWeight: checked || isToday ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
    );

    // 只有“今天”呼吸；签到圆与普通日期保持静止。
    return Center(child: isToday ? CheckinTodayCircle(child: circle) : circle);
  }
}
