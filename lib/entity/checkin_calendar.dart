// 某个月的签到月历数据（0150 的 my_checkin_calendar 返回）。
//
// 首页签到区按月翻页：每个月一次 RPC，Store 缓存。字段名与 jsonb 键逐字对应。

class CheckinCalendar {
  const CheckinCalendar({
    required this.month,
    required this.today,
    required this.todayChecked,
    required this.checkedDays,
    required this.streakDays,
    required this.totalDays,
    required this.dailyGoal,
    required this.todayAnswers,
  });

  /// `YYYY-MM`（请求的月份，服务端已归一到月初）。
  final String month;

  /// 北京时间的今天 `YYYY-MM-DD`。
  final String today;

  /// 今天是否已签到。
  final bool todayChecked;

  /// 本月的签到日（`YYYY-MM-DD`）。
  final Set<String> checkedDays;

  final int streakDays;
  final int totalDays;
  final int dailyGoal;

  /// 今天已答题数（北京日，count(*)；顺序练习不写 practice_answers，可能为 0）。
  final int todayAnswers;

  factory CheckinCalendar.fromJson(Map<String, dynamic> json) {
    final days = (json['days'] as List?) ?? const [];
    return CheckinCalendar(
      month: json['month'] as String? ?? '',
      today: json['today'] as String? ?? '',
      todayChecked: json['today_checked'] as bool? ?? false,
      checkedDays: {
        for (final day in days)
          if (day is String) day,
      },
      streakDays: (json['streak_days'] as num?)?.toInt() ?? 0,
      totalDays: (json['total_days'] as num?)?.toInt() ?? 0,
      dailyGoal: (json['daily_goal'] as num?)?.toInt() ?? 20,
      todayAnswers: (json['today_answers'] as num?)?.toInt() ?? 0,
    );
  }

  CheckinCalendar copyWith({
    String? month,
    String? today,
    bool? todayChecked,
    Set<String>? checkedDays,
    int? streakDays,
    int? totalDays,
    int? dailyGoal,
    int? todayAnswers,
  }) => CheckinCalendar(
    month: month ?? this.month,
    today: today ?? this.today,
    todayChecked: todayChecked ?? this.todayChecked,
    checkedDays: checkedDays ?? this.checkedDays,
    streakDays: streakDays ?? this.streakDays,
    totalDays: totalDays ?? this.totalDays,
    dailyGoal: dailyGoal ?? this.dailyGoal,
    todayAnswers: todayAnswers ?? this.todayAnswers,
  );

  static String monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';
}
