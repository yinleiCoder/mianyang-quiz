// 学生自己的学习画像卡片：雷达图 + 画像标签 + 一句总结 + 六轴数值。
//
// 2026-11-30 起同班同学也能看到彼此的画像（详情页的「班级」对比），
// 所以副标题不再写「只对自己可见」；同学对比用 learning_profile_compare.dart。
// persona/summary 来自 utils/profile_persona.dart（与网页端镜像）。
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/profile_persona.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/duo_card.dart';
import 'package:mianyang_quiz/widgets/duo_chip.dart';
import 'package:mianyang_quiz/widgets/learning_profile_radar.dart';
import 'package:mianyang_quiz/widgets/learning_profile_stat.dart';

class LearningProfileView extends StatelessWidget {
  const LearningProfileView({super.key, required this.profile, this.action});

  final LearningProfile profile;

  /// 卡片右下角的可选动作（首页传「查看详情」；详情页不传）。
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
      height: 1.5,
    );
    final persona = buildProfilePersona(profile.axes);
    final summary = buildProfileSummary(profile.axes, persona);
    final sufficient = profile.axes
        .where((axis) => axis.score != null && axis.sufficient)
        .length;
    final canDraw = sufficient >= 5;
    final missing = profile.axes.where((axis) => axis.score == null).toList();
    final effort = profile.axisOf('effort');
    final accuracy = profile.axisOf('accuracy');
    final mastery = profile.axisOf('mastery');
    final activeDays = effort?.raw['active_days_28'];
    // 掌握力的窗口服务端写在 raw 里（当前 365 天）；读不到时退回 365。
    final masteryWindow = mastery?.raw['window_days'];
    final masteryDays = masteryWindow is num ? masteryWindow.toInt() : 365;

    return DuoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.radar_rounded, size: 20.r, color: scheme.primary),
              SizedBox(width: AppMetrics.gapSm.r),
              Expanded(
                child: Text(
                  '我的学习画像',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              DuoChip(
                label: persona.label,
                tone: DuoChipTone.brand,
                dense: true,
              ),
            ],
          ),
          SizedBox(height: AppMetrics.gapXs.r),
          Text(
            // 六轴的窗口并不相同：掌握力 365 天，勤奋/进步 28 天，其余才是 90 天。
            // 以前只写「数据窗口 90 天」，会让用户拿 90 天的准确率去解释 365 天的掌握力。
            '本班同学可见 · 掌握力 $masteryDays 天，'
            '其余 ${profile.windowDays} 天（勤奋/进步 28 天）',
            style: muted,
          ),
          if (canDraw) ...[
            SizedBox(height: AppMetrics.gapMd.r),
            LearningProfileRadar(axes: profile.axes),
            if (missing.isNotEmpty)
              Text(
                '数据不足：${missing.map((axis) => axis.label).join('、')}（图上按 0 显示）',
                style: muted?.copyWith(color: scheme.tertiary),
              ),
          ] else ...[
            SizedBox(height: AppMetrics.gapMd.r),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(AppMetrics.gapMd.r),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '画像还在成长中',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: AppMetrics.gapXs.r),
                  Text(
                    // 门槛是各轴独立的（见 learning_profile_methodology.dart），
                    // 旧文案「每题至少 5 份已判分作答、连续 5 天活跃」写错了。
                    '再完成一些练习，让至少 5 个维度达到样本门槛'
                    '（准确率需 90 天内 20 次作答、知识面需 3 个知识点、'
                    '稳定性需 5 个活跃日等），就能画出完整六轴。',
                    style: muted,
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: AppMetrics.gapMd.r),
          Wrap(
            spacing: 6.r,
            runSpacing: 6.r,
            children: profile.axes
                .map(
                  (axis) => DuoChip(
                    label: '${axis.label} ${axis.score?.round() ?? '—'}',
                    dense: true,
                  ),
                )
                .toList(),
          ),
          SizedBox(height: AppMetrics.gapMd.r),
          Row(
            children: [
              Expanded(
                child: LearningProfileStat(
                  // 2026-11-30 起是「练习日 ∪ 签到日」，不只是练习天数（0155）。
                  label: '活跃天数（28 天）',
                  value: activeDays is num ? '${activeDays.toInt()} 天' : '—',
                ),
              ),
              SizedBox(width: AppMetrics.gapSm.r),
              Expanded(
                child: LearningProfileStat(
                  // 带上窗口：首页那格「正确率」是累计口径（含人工判分），
                  // 与这里的 90 天自动判分口径可能不同，不标出来会被当成数据错误。
                  label: '准确率（90 天）',
                  value: _scoreText(accuracy?.score, '%'),
                ),
              ),
              SizedBox(width: AppMetrics.gapSm.r),
              Expanded(
                child: LearningProfileStat(
                  label: '掌握力',
                  value: _scoreText(mastery?.score, ' 分'),
                ),
              ),
            ],
          ),
          SizedBox(height: AppMetrics.gapMd.r),
          Text(summary, style: theme.textTheme.bodyMedium),
          if (profile.caveats.isNotEmpty) ...[
            SizedBox(height: AppMetrics.gapSm.r),
            Text(profile.caveats.join('；'), style: muted),
          ],
          if (action != null) ...[
            SizedBox(height: AppMetrics.gapSm.r),
            Align(alignment: Alignment.centerRight, child: action!),
          ],
        ],
      ),
    );
  }

  String _scoreText(double? value, String suffix) {
    return value == null ? '—' : '${value.round()}$suffix';
  }
}
