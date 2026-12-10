// 自定义时长：分 / 秒两个数字框。
//
// 不用单个 "mm:ss" 文本框：手机键盘上没有稳定的冒号，输入中文冒号后
// 解析还要再做一次归一。两个数字框 + 按钮禁用即可表达全部约束。
// 合法范围与 CountdownController 一致（1 秒 ~ 99:59）。

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/pages/tools/state/countdown_controller.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';

class CustomDurationDialog extends StatefulWidget {
  const CustomDurationDialog({super.key, required this.initial});

  final Duration initial;

  static Future<Duration?> show(
    BuildContext context, {
    required Duration initial,
  }) {
    return showDialog<Duration>(
      context: context,
      builder: (_) => CustomDurationDialog(initial: initial),
    );
  }

  @override
  State<CustomDurationDialog> createState() => _CustomDurationDialogState();
}

class _CustomDurationDialogState extends State<CustomDurationDialog> {
  late final TextEditingController _minutes;
  late final TextEditingController _seconds;

  @override
  void initState() {
    super.initState();
    _minutes = TextEditingController(text: '${widget.initial.inMinutes}');
    _seconds = TextEditingController(text: '${widget.initial.inSeconds % 60}');
  }

  @override
  void dispose() {
    _minutes.dispose();
    _seconds.dispose();
    super.dispose();
  }

  /// 非法返回 null；合法时返回总时长。
  Duration? get _value {
    final minutes = int.tryParse(_minutes.text) ?? 0;
    final seconds = int.tryParse(_seconds.text) ?? 0;
    if (seconds > 59) return null;
    final total = Duration(minutes: minutes, seconds: seconds);
    if (total < CountdownController.minDuration) return null;
    if (total > CountdownController.maxDuration) return null;
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final value = _value;

    return AlertDialog(
      title: const Text('自定义时长'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _field(_minutes, '分', 'countdown-custom-minutes'),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppMetrics.gapSm.r),
                child: Text(':', style: AppTextStyles.sectionTitle(context)),
              ),
              Expanded(
                child: _field(_seconds, '秒', 'countdown-custom-seconds'),
              ),
            ],
          ),
          SizedBox(height: AppMetrics.gapSm.r),
          Text(
            value == null
                ? '请输入 1 秒 ~ 99:59 之间的时长'
                : '共 ${Formatters.duration(value.inMilliseconds)}',
            style: AppTextStyles.caption(context).copyWith(
              color: value == null ? scheme.error : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: value == null
              ? null
              : () => Navigator.of(context).pop(value),
          child: const Text('确定'),
        ),
      ],
    );
  }

  Widget _field(TextEditingController controller, String label, String key) {
    return TextField(
      key: ValueKey(key),
      controller: controller,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      maxLength: 2,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, counterText: ''),
      onChanged: (_) => setState(() {}),
    );
  }
}
