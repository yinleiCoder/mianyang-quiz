// 完成练习后的签到弹窗（参考「不背单词」的签到成功弹窗）。
//
// 2026-11-30 口径：**只有完成练习才弹**；点「Peng 一下」才写 daily_checkins。
// 打开 App 不再自动签到，考试也不弹。今日已签到 / 取不到状态时不打扰。
//
// 2026-12-01 起按用户要求用熊猫/Lottie：签到前是兴奋熊猫，签到成功后播放
// 「签到成功弹窗.json」（一次）。仍不发明虚拟货币/金币——截图里的「今日奖励」
// 在这里表达为「连续签到 +1」横幅。

import 'dart:math' as math;

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/pages/practice/widgets/checkin_dialog_art.dart';
import 'package:mianyang_quiz/pages/practice/widgets/checkin_dialog_stat.dart';
import 'package:provider/provider.dart';

/// 结果页调用：先确认今天没签到，再弹窗。
/// [sessionAnswered] 是本场练习答过的题数——顺序练习不写 practice_answers 时
/// 「今日学习」也不会显示 0。
Future<void> maybeShowCheckinPrompt(
  BuildContext context, {
  required int sessionAnswered,
}) async {
  final store = context.read<CheckinStore>();
  final checked = await store.ensureToday();
  if (!context.mounted) return;
  // null = 取不到状态（断网），无法判断是否已签，不弹。
  if (checked != false) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => _CheckinPromptDialog(sessionAnswered: sessionAnswered),
  );
}

class _CheckinPromptDialog extends StatefulWidget {
  const _CheckinPromptDialog({required this.sessionAnswered});

  final int sessionAnswered;

  @override
  State<_CheckinPromptDialog> createState() => _CheckinPromptDialogState();
}

class _CheckinPromptDialogState extends State<_CheckinPromptDialog> {
  bool _saving = false;
  bool _done = false;
  String? _error;

  Future<void> _sign() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await context.read<CheckinStore>().recordToday();
    if (!mounted) return;
    setState(() {
      _saving = false;
      _done = ok;
      _error = ok ? null : '签到失败，请稍后再试';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final store = context.watch<CheckinStore>();
    final streak = store.streakDays;
    final total = store.data?.totalDays ?? 0;
    final todayAnswers = math.max(
      store.todayAnswers,
      widget.sessionAnswered,
    );

    return Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: 24.r, vertical: 24.r),
      // 桌面端 Dialog 会跟着内容一直撑宽（intrinsic 宽度）：钉一个手机宽度的上限。
      constraints: BoxConstraints(maxWidth: 360.r),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppMetrics.gapLg.r,
          AppMetrics.gapLg.r,
          AppMetrics.gapLg.r,
          AppMetrics.gapLg.r,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_done)
              Container(
                padding: EdgeInsets.symmetric(vertical: AppMetrics.gapSm.r),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppMetrics.radiusButton.r),
                ),
                child: Text(
                  '连续签到 +1',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (!_done) SizedBox(height: AppMetrics.gapLg.r),
            // 签到前是熊猫，签到成功后换成小熊跳舞的 Lottie（只播一次）。
            Center(child: CheckinDialogArt(done: _done)),
            SizedBox(height: AppMetrics.gapMd.r),
            Text(
              _done ? '签到成功!' : '练习完成啦',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: AppMetrics.gapXs.r),
            Text(
              _done ? '明天再来，连续签到会继续累计。' : '点一下 Peng，记录今天的签到。',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption(
                context,
              ).copyWith(color: scheme.onSurfaceVariant),
            ),
            SizedBox(height: AppMetrics.gapLg.r),
            Divider(height: 1, color: scheme.outlineVariant),
            SizedBox(height: AppMetrics.gapLg.r),
            Row(
              children: [
                Expanded(
                  child: CheckinDialogStat(label: '连续签到', value: '$streak 天'),
                ),
                Expanded(
                  child: CheckinDialogStat(label: '累计打卡', value: '$total 天'),
                ),
                Expanded(
                  child: CheckinDialogStat(
                    label: '今日学习',
                    value: '$todayAnswers 题',
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              SizedBox(height: AppMetrics.gapMd.r),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppTextStyles.caption(
                  context,
                ).copyWith(color: scheme.error),
              ),
            ],
            SizedBox(height: AppMetrics.gapLg.r),
            if (_done)
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('完成'),
              )
            else
              FilledButton(
                onPressed: _saving ? null : _sign,
                child: _saving
                    ? SizedBox(
                        width: 18.r,
                        height: 18.r,
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Peng 一下'),
              ),
            if (!_done)
              TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: const Text('下次再说'),
              ),
          ],
        ),
      ),
    );
  }
}

