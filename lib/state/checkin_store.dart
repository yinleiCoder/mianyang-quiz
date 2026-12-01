// 云端签到状态：按月的签到月历 + 连续/累计天数 + 今日目标。
//
// 2026-11-30 口径变更：**不再"进入软件就算打卡"**。完成一次练习后由结果页弹窗，
// 用户点「Peng 一下」才写 daily_checkins。首页月历只读。
//
// 为什么进全局 Store：首页（月历/统计）与设置页（改目标）读同一份数字，
// 各处各拉一次会出现"首页显示 7 天、设置页显示 6 天"的漂移。
//
// 失败静默保留旧数据：签到是激励，不是门槛，断网时不该把首页变成错误页。

import 'package:flutter/foundation.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';

class CheckinStore extends ChangeNotifier {
  CheckinStore(this._repository);

  final CheckinRepository _repository;

  CheckinStatus? _data;
  bool _recording = false;
  String? _error;

  /// `YYYY-MM` → 该月月历。首页左右翻月时复用，避免反复打 RPC。
  final Map<String, CheckinCalendar> _months = {};
  final Set<String> _loadingMonths = {};

  /// 当前签到状态；null = 还没成功取过任何数据。
  CheckinStatus? get data => _data;

  bool get recording => _recording;

  /// 最近一次失败的中文说明（成功后清空）。
  String? get error => _error;

  int get streakDays => _data?.streakDays ?? 0;

  /// 今日目标题数。未取到云端值时用 **20**（用户 2026-10-24 定的默认值）。
  int get dailyGoal => _data?.dailyGoal ?? 20;

  /// 今天是否已签到（当前月的月历数据；没加载过时按 false）。
  bool get todayChecked => calendarFor(DateTime.now())?.todayChecked ?? false;

  /// 今日已答题数（优先读当前月月历；顺序练习不写 practice_answers 时可能为 0）。
  int get todayAnswers =>
      calendarFor(DateTime.now())?.todayAnswers ?? _data?.todayAnswers ?? 0;

  CheckinCalendar? calendarFor(DateTime month) =>
      _months[CheckinCalendar.monthKey(month)];

  /// 读某个月的签到月历。失败保留旧数据并记下 error，不抛给页面。
  Future<CheckinCalendar?> loadMonth(
    DateTime month, {
    bool force = false,
  }) async {
    final key = CheckinCalendar.monthKey(month);
    final cached = _months[key];
    if (!force && cached != null) return cached;
    if (_loadingMonths.contains(key)) return cached;
    _loadingMonths.add(key);
    try {
      final calendar = await _repository.fetchCalendar(month);
      _months[key] = calendar;
      _applyCalendar(calendar);
      _error = null;
      notifyListeners();
      return calendar;
    } catch (error) {
      _error = error is AppException ? error.message : '签到数据加载失败';
      return cached;
    } finally {
      _loadingMonths.remove(key);
    }
  }

  /// 结果页弹窗用：确保当前月已加载，返回今天是否已签到。
  /// null = 取不到（网络失败），此时**不要**弹窗（无法判断是否已签）。
  Future<bool?> ensureToday() async {
    final now = DateTime.now();
    final calendar =
        calendarFor(now) ?? await loadMonth(now);
    return calendar?.todayChecked;
  }

  /// 完成练习后点「Peng 一下」：幂等记一次签到，并同步更新当前月缓存。
  /// 返回 true = 已签到（含本来就是今天）；false = 失败，弹窗据此显示重试。
  Future<bool> recordToday({bool silent = true}) async {
    if (_recording) return false;
    final today = _todayKey();
    if (_data != null && _data!.day == today) return true;
    _recording = true;
    if (!silent) notifyListeners();
    try {
      final status = await _repository.recordToday();
      _data = status;
      _applyRecord(status);
      _error = null;
      return true;
    } catch (error) {
      _error = error is AppException ? error.message : '签到失败';
      return false;
    } finally {
      _recording = false;
      notifyListeners();
    }
  }

  /// 保存目标（服务端校验 5~200）。失败时抛给调用方去弹提示，本地值不先改。
  Future<void> saveGoal(int goal) async {
    final value = await _repository.setDailyGoal(goal);
    setGoalLocally(value);
  }

  /// 本地先改目标：设置页保存后立即反映在首页，不必等一次 RPC 回来再刷新。
  void setGoalLocally(int goal) {
    _data = (_data ?? const CheckinStatus()).copyWith(dailyGoal: goal);
    notifyListeners();
  }

  void _applyCalendar(CheckinCalendar calendar) {
    // 月历是服务端的权威数据；用它的全局统计校准 _data。
    _data = CheckinStatus(
      day: calendar.todayChecked ? calendar.today : '',
      streakDays: calendar.streakDays,
      totalDays: calendar.totalDays,
      dailyGoal: calendar.dailyGoal,
      todayAnswers: calendar.todayAnswers,
    );
  }

  void _applyRecord(CheckinStatus status) {
    final now = DateTime.now();
    final key = CheckinCalendar.monthKey(now);
    final calendar = _months[key];
    if (calendar == null) return;
    final day = status.day.isEmpty ? calendar.today : status.day;
    _months[key] = calendar.copyWith(
      todayChecked: true,
      checkedDays: {...calendar.checkedDays, day},
      streakDays: status.streakDays,
      totalDays: status.totalDays,
      dailyGoal: status.dailyGoal,
      todayAnswers: status.todayAnswers > 0
          ? status.todayAnswers
          : calendar.todayAnswers,
    );
  }

  /// 北京时间（UTC+8）的 `YYYY-MM-DD`。库里按北京时间切日，客户端判断"今天是否已签"
  /// 必须用同一个日界。
  static String _todayKey() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 8));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${now.year}-${two(now.month)}-${two(now.day)}';
  }

  void clear() {
    _data = null;
    _error = null;
    _recording = false;
    _months.clear();
    _loadingMonths.clear();
    notifyListeners();
  }
}
