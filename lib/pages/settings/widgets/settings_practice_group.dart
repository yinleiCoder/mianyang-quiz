// 设置页「练习偏好」组：打乱选项顺序 / 练题音效 / 答对后自动跳转。
//
// 三项都是本机偏好，改动即时持久化；练习页与开始练习页不再出现这些开关。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:provider/provider.dart';

class SettingsPracticeGroup extends StatelessWidget {
  const SettingsPracticeGroup({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sound = context.watch<SfxService>();
    final prefs = context.watch<PracticePrefsStore>();
    final caption = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final contentPadding = EdgeInsets.symmetric(
      horizontal: AppMetrics.gapLg.r,
      vertical: AppMetrics.gapXs.r,
    );

    return GroupedListCard(
      children: [
        SwitchListTile(
          contentPadding: contentPadding,
          value: prefs.shuffleOptions,
          onChanged: (value) => context.read<PracticePrefsStore>().setShuffleOptions(value),
          title: const Text('打乱选项顺序'),
          subtitle: Text(
            '同一道题反复练时，记住「A 是对的」没有意义；考试始终按卷面顺序',
            style: caption,
          ),
        ),
        SwitchListTile(
          contentPadding: contentPadding,
          value: sound.enabled,
          onChanged: (value) => context.read<SfxService>().setEnabled(value),
          title: const Text('练题音效'),
          subtitle: Text('答对、答错各有一记提示音（开关记在这台设备上）', style: caption),
        ),
        SwitchListTile(
          contentPadding: contentPadding,
          value: prefs.autoAdvance,
          onChanged: (value) => context.read<PracticePrefsStore>().setAutoAdvance(value),
          title: const Text('答对后自动跳转'),
          subtitle: Text(
            '即时练习答对后 1 秒进入下一题；关掉就停在本题看解析',
            style: caption,
          ),
        ),
      ],
    );
  }
}
