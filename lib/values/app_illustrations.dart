// 插图与动画资源的唯一路径表（2026-12-01 接入）。
//
// 为什么集中：动画文件是中文名，页面里散写 `'assets/animations/等待.json'`
// 一旦拼错只会在运行时黑屏，而且改资源名要全仓搜。这里与 pubspec 的
// `assets/animations/`、`assets/svgs/` 两行一一对应。
// Lottie 统一走 widgets/app_lottie.dart，熊猫 SVG 统一走 widgets/app_panda.dart。

abstract final class AppAnimations {
  /// 加载中（猫在玩球，约 4s 循环）。
  static const String waiting = 'assets/animations/等待.json';

  /// 空状态（没有数据）。
  static const String empty = 'assets/animations/没有数据.json';

  /// 签到成功（小熊跳舞，一次性播放）。
  static const String checkinSuccess = 'assets/animations/签到成功弹窗.json';

  /// 练习结束（彩带，一次性播放）。
  static const String practiceEnd = 'assets/animations/练习结束.json';

  /// 考试结束（奖杯，一次性播放）。
  static const String examEnd = 'assets/animations/考试结束.json';

  /// 连续签到火苗（0.5k 画布，竖构图）。
  static const String flame = 'assets/animations/火苗.json';

  /// 首页签到区宽屏空白处的装饰动画（910KB，只在 ≥900 宽构建）。
  static const String checkinShowcase = 'assets/animations/首页签到处展览.json';
}

abstract final class AppPandas {
  static const String excited = 'assets/svgs/兴奋.svg';
  static const String tongue = 'assets/svgs/吐舌.svg';
  static const String playing = 'assets/svgs/和朋友玩耍.svg';
  static const String comfort = 'assets/svgs/安慰.svg';
  static const String happy = 'assets/svgs/开心.svg';
  static const String joyful = 'assets/svgs/愉悦.svg';
  static const String wave = 'assets/svgs/打招呼.svg';
  static const String inspired = 'assets/svgs/振奋.svg';
  static const String cheerful = 'assets/svgs/欢快.svg';
  static const String delighted = 'assets/svgs/欣喜.svg';
  static const String thoughtful = 'assets/svgs/沉思.svg';
  static const String content = 'assets/svgs/满足.svg';
}
