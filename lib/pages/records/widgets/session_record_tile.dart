// 练习记录列表的一行。
//
// 职责：把一次会话的「来源 / 状态 / 题数 / 正确率 / 用时 / 开始时间」摆成固定版式，
// 并按状态给出不同的主动作——进行中给「继续练习」，已结束给「查看复盘」。
// 不负责：取数与跳转（回调由页面给），也不认识路由。
//
// 进行中的行**不显示正确率**：它的分母是总题数（与交卷结算同口径），
// 没交卷时这个数字会随每答一题往下掉，摆出来只会让人以为「越练越差」。改显示已答进度。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';

class SessionRecordTile extends StatelessWidget {
  const SessionRecordTile({
    super.key,
    required this.record,
    this.onOpen,
    this.onContinue,
  });

  final PracticeSessionRecord record;

  /// 点整行或「查看复盘」。
  final VoidCallback? onOpen;

  /// 进行中的会话点「继续练习」；为 null 时整行不可点。
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final active = !record.isFinished;
    final action = active ? onContinue : onOpen;

    return DuoCard(
      onTap: action,
      // 白卡（同题库列表；复盘页刻意不改，见 review_question_card.dart）
      color: AppSurfaces.contentCard(Theme.of(context).colorScheme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppMetrics.gapXs.r,
                  runSpacing: AppMetrics.gapXs.r,
                  children: [
                    DuoChip(
                      label: record.sourceValue.label,
                      tone: DuoChipTone.brand,
                      dense: true,
                    ),
                    DuoChip(
                      label: record.statusValue.label,
                      tone: _statusTone(record.statusValue),
                      dense: true,
                    ),
                    // 课堂讲练单独标一下：它和别的记录不是一回事（不计分、不进错题本）
                    if (!record.scored)
                      const DuoChip(
                        label: '课堂讲练',
                        tone: DuoChipTone.neutral,
                        dense: true,
                      ),
                  ],
                ),
              ),
              SizedBox(width: AppMetrics.gapSm.r),
              Text(
                Formatters.dateTime(record.startedAt),
                style: AppTextStyles.caption(context)
                    .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          SizedBox(height: AppMetrics.gapMd.r),
          // 2026-11-30（第二轮用户要求）：已结束的「查看复盘」不再单独占一整行、
          // 不带边框和图标，缩成小字与左侧汇总同一行（见 _ReviewAction）。
          // 进行中的「继续练习」仍是主动作，保留整颗按钮。
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(_summary(record), style: AppTextStyles.body(context)),
              ),
              if (!active) ...[
                SizedBox(width: AppMetrics.gapSm.r),
                _ReviewAction(onPressed: onOpen),
              ],
            ],
          ),
          if (active) ...[
            SizedBox(height: AppMetrics.gapMd.r),
            Align(
              alignment: Alignment.centerRight,
              child: DuoButton(
                label: '继续练习',
                icon: Icons.play_arrow_rounded,
                compact: true,
                expand: false,
                onPressed: onContinue,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 「查看复盘」：已结束会话的行尾小字入口。
///
/// 不要边框、不要图标、不要按钮那么高（2026-11-30 第二轮用户要求），
/// 所以不用 DuoButton（compact 也还有 48 高），走 TextButton 收紧内边距与触控目标。
/// 触控目标变小无所谓：整张卡片本身就可点，这里只是"看得见的入口"。
class _ReviewAction extends StatelessWidget {
  const _ReviewAction({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: Size.zero,
        padding: EdgeInsets.symmetric(
          horizontal: AppMetrics.gapSm.r,
          vertical: AppMetrics.gapXs.r,
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        textStyle: AppTextStyles.label(context),
      ),
      child: const Text('查看复盘'),
    );
  }
}

/// 状态语气：进行中是「待办」、已完成是「成功」、已放弃是中性（不指责用户）。
DuoChipTone _statusTone(SessionStatus status) => switch (status) {
  SessionStatus.active => DuoChipTone.warning,
  SessionStatus.submitted => DuoChipTone.success,
  SessionStatus.abandoned => DuoChipTone.neutral,
};

String _summary(PracticeSessionRecord record) {
  if (!record.isFinished) {
    return '已答 ${record.answeredCount}/${record.totalCount} 题'
        ' · 已对 ${record.correctCount} 题';
  }
  // 不计分的（课堂顺序练习）**不报正确率**：这一轮压根没往服务端写作答，
  // correct_count 恒为 0，照常显示就是一句"正确率 0%"的假话。
  if (!record.scored) {
    return '课堂讲练 · 共 ${record.totalCount} 题'
        ' · 用时 ${Formatters.duration(record.durationMs)}'
        ' · 不计入统计';
  }
  return '共 ${record.totalCount} 题'
      ' · 正确率 ${Formatters.percent(record.accuracy)}'
      ' · 用时 ${Formatters.duration(record.durationMs)}';
}
