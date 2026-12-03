// 学习提醒的时区解析：把系统时区 ID 变成 tz 包能用的 Location。
//
// 从 notification_service.dart 拆出来（那个文件贴着 200 行上限）。这里只有纯函数，
// 不碰插件，单测直接覆盖；每日排期与测试提醒共用同一份口径。
//
// 2026-12-03 真机故障：Android 把时区选成「固定偏移」时，系统给出的是
// `GMT+08:00` 这类名字，而 tz 数据库里没有它 —— 以前 `tz.getLocation` 抛的
// LocationNotFoundException 被 showTest 的 catch 吞成了「测试提醒发送失败」。

import 'package:timezone/timezone.dart' as tz;

/// 把系统给的时区 ID 解析成 [tz.Location]。
///
/// Android 的时区 ID 不一定是 IANA 名字：用户把时区选成「固定偏移」时，
/// `ZoneId.systemDefault().id` 会返回 `GMT+08:00` 这类名字，而 tz 数据库里
/// 没有它（只有 `Etc/GMT±h` 这种整点别名）。
///
/// 顺序：IANA 原名 → 固定偏移解析 → 东八区兜底。本应用只服务中国用户，
/// 最后那档宁可差几个小时，也不能让功能整个不可用。
tz.Location resolveLocalLocation(String identifier) {
  try {
    return tz.getLocation(identifier);
  } on tz.LocationNotFoundException {
    // 继续走固定偏移解析
  }
  final offset = parseFixedOffset(identifier) ?? const Duration(hours: 8);
  // 无跳变、无夏令时的单时区 Location：timezone 包对空 transition 列表
  // 一律返回 zones.first（见 Location.lookupTimeZone）。
  return tz.Location(identifier, const [], const [], [
    tz.TimeZone(offset, isDst: false, abbreviation: identifier),
  ]);
}

/// 解析 `GMT+08:00` / `UTC-05:30` / `GMT+8` / `+08:00` 这类固定偏移时区 ID。
///
/// 解析不出来（如厂商自造的 `CST`）返回 null，由调用方兜底。
Duration? parseFixedOffset(String identifier) {
  final match = RegExp(
    r'^(?:GMT|UTC)?([+-])(\d{1,2})(?::?(\d{2}))?(?::?(\d{2}))?$',
    caseSensitive: false,
  ).firstMatch(identifier.trim());
  if (match == null) return null;
  final hours = int.parse(match.group(2)!);
  final minutes = int.tryParse(match.group(3) ?? '') ?? 0;
  final seconds = int.tryParse(match.group(4) ?? '') ?? 0;
  // 现实中的时区偏移最大 ±14:00；越界视为解析失败
  if (hours > 14 || minutes > 59 || seconds > 59) return null;
  final offset = Duration(hours: hours, minutes: minutes, seconds: seconds);
  return match.group(1) == '-' ? -offset : offset;
}
