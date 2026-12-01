// 学习画像详情页的「看谁」选择条：我的 / 班级；选班级后再选一位同学。
//
// 只负责控件与状态展示：取数、缓存都在 learning_profile_controller。
// 窄屏（<420）把同学下拉换到第二行——两个控件并排会在 320 宽溢出。
//
// 没有班级时「班级」置灰并给一句原因（不是静默隐藏：学生要知道为什么少了这个选项）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/pages/analytics/state/learning_profile_controller.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/values/values.dart';

class LearningProfileScopeBar extends StatelessWidget {
  const LearningProfileScopeBar({
    super.key,
    required this.scope,
    required this.hasClass,
    required this.classmatesState,
    required this.selectedClassmateId,
    required this.onScopeChanged,
    required this.onClassmateChanged,
    required this.onRetryClassmates,
  });

  final ProfileScope scope;
  final bool hasClass;
  final AsyncValue<List<Classmate>> classmatesState;
  final String? selectedClassmateId;
  final ValueChanged<ProfileScope> onScopeChanged;
  final ValueChanged<String?> onClassmateChanged;
  final VoidCallback onRetryClassmates;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final selector = SegmentedButton<ProfileScope>(
      showSelectedIcon: false,
      segments: [
        const ButtonSegment(value: ProfileScope.mine, label: Text('我的')),
        ButtonSegment(
          value: ProfileScope.classScope,
          enabled: hasClass,
          label: const Text('班级'),
        ),
      ],
      selected: {scope},
      onSelectionChanged: (picked) => onScopeChanged(picked.first),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (scope != ProfileScope.classScope || !hasClass)
          Align(alignment: Alignment.centerLeft, child: selector)
        else
          _withClassmate(
            context,
            selector,
            _ClassmateDropdown(
              state: classmatesState,
              selectedId: selectedClassmateId,
              onChanged: onClassmateChanged,
              onRetry: onRetryClassmates,
            ),
          ),
        if (!hasClass) ...[
          SizedBox(height: AppMetrics.gapXs.r),
          Text('还没有班级，暂不能看同学画像', style: muted),
        ],
      ],
    );
  }

  Widget _withClassmate(BuildContext context, Widget selector, Widget dropdown) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: Alignment.centerLeft, child: selector),
              SizedBox(height: AppMetrics.gapSm.r),
              dropdown,
            ],
          );
        }
        return Row(
          children: [
            selector,
            SizedBox(width: AppMetrics.gapMd.r),
            Expanded(child: dropdown),
          ],
        );
      },
    );
  }
}

class _ClassmateDropdown extends StatelessWidget {
  const _ClassmateDropdown({
    required this.state,
    required this.selectedId,
    required this.onChanged,
    required this.onRetry,
  });

  final AsyncValue<List<Classmate>> state;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final VoidCallback onRetry;

  static const _decoration = InputDecoration(
    labelText: '对比同学',
    prefixIcon: Icon(Icons.person_outline_rounded),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return switch (state) {
      AsyncLoading<List<Classmate>>() => const InputDecorator(
        decoration: _decoration,
        child: Text('正在加载同学…'),
      ),
      AsyncFailure<List<Classmate>>(:final error) => Row(
        children: [
          Expanded(child: Text(error.message, style: muted)),
          TextButton(onPressed: onRetry, child: const Text('重试')),
        ],
      ),
      AsyncData<List<Classmate>>(:final value) when value.isEmpty =>
        const InputDecorator(
          decoration: _decoration,
          child: Text('本班还没有其他同学'),
        ),
      AsyncData<List<Classmate>>(:final value) => DropdownButtonFormField<String>(
        initialValue: value.any((mate) => mate.userId == selectedId)
            ? selectedId
            : null,
        isExpanded: true,
        decoration: _decoration,
        hint: const Text('选一位同学'),
        items: [
          for (final mate in value)
            DropdownMenuItem(
              value: mate.userId,
              child: Text(
                mate.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: onChanged,
      ),
    };
  }
}
