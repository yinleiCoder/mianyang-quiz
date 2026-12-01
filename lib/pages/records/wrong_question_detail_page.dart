// 错题详情：题干、选项、解析、标准答案 + 当时那份错答。
//
// 2026-11-30 新增。入口是错题本列表（/records/wrong/:questionId）。
// 与题库详情不同：这里走自读 RPC，把 practice_answers 里的那份错答一起取回来，
// 复用复盘卡 ReviewQuestionCard，学生能同时看到"标准答案"和"我选错的那项"。

import 'package:go_router/go_router.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/records/widgets/review_question_card.dart';
import 'package:provider/provider.dart';

class WrongQuestionDetailPage extends StatefulWidget {
  const WrongQuestionDetailPage({super.key, required this.questionId});

  final String questionId;

  @override
  State<WrongQuestionDetailPage> createState() =>
      _WrongQuestionDetailPageState();
}

class _WrongQuestionDetailPageState extends State<WrongQuestionDetailPage> {
  AsyncValue<WrongQuestionDetail> _state = const AsyncLoading();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _state = const AsyncLoading());
    try {
      final detail =
          await context.read<ListRepository>().fetchWrongQuestionDetail(
        widget.questionId,
      );
      if (!mounted) return;
      setState(() => _state = AsyncData(detail));
    } catch (error) {
      if (!mounted) return;
      setState(() => _state = AsyncFailure(mapError(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('错题详情')),
      body: SafeArea(
        child: AsyncView<WrongQuestionDetail>(
          state: _state,
          loadingMessage: '正在加载错题…',
          onRetry: _load,
          builder: (detail) => _body(context, detail),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, WrongQuestionDetail detail) {
    final item = detail.item;
    if (!detail.found || item == null) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: '这道错题已不可用',
        message: '题目可能已被删除，或当时的作答版本已不存在。记录仍保留在错题本里。',
        action: TextButton(
          onPressed: () => context.pop(),
          child: const Text('返回错题本'),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.all(AppMetrics.pagePadding.r),
      children: [
        if (detail.updated)
          _Banner(
            icon: Icons.update_rounded,
            title: '该题已更新',
            message: '以下为你作答时的第 ${detail.versionNo ?? '—'} 版内容。',
            action: TextButton(
              onPressed: () =>
                  context.push(AppRoutes.questionDetailOf(widget.questionId)),
              child: const Text('查看当前题目'),
            ),
          ),
        if (detail.source == 'current')
          const _Banner(
            icon: Icons.info_outline_rounded,
            title: '作答版本已不存在',
            message: '以下为当前版本内容；你的错答仍按原记录展示。',
          ),
        if (detail.updated || detail.source == 'current')
          SizedBox(height: AppMetrics.gapMd.r),
        ReviewQuestionCard(index: 0, item: item, record: detail.record),
        SizedBox(height: AppMetrics.gapMd.r),
        Text(
          '累计答错 ${detail.wrongCount} 次'
          '${detail.answeredAt == null ? '' : ' · 最近 ${Formatters.relative(detail.answeredAt)}'}',
          textAlign: TextAlign.center,
          style: AppTextStyles.caption(
            context,
          ).copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DuoCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20.r, color: scheme.primary),
          SizedBox(width: AppMetrics.gapSm.r),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.label(
                    context,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: AppMetrics.gapXs.r),
                Text(
                  message,
                  style: AppTextStyles.caption(
                    context,
                  ).copyWith(color: scheme.onSurfaceVariant),
                ),
                if (action != null) Align(alignment: Alignment.centerLeft, child: action),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
