// 加载中：整屏或整块的等待态。
//
// 职责：居中一只等待动画（2026-12-01 起用 等待.json 替换转圈），可选一句说明
//（如「正在批改…」），让等待有上下文。
// 不负责：骨架屏（列表骨架另行实现）、也不负责超时重试（ErrorState 的事）。

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/values/values.dart';
import 'package:mianyang_quiz/widgets/app_lottie.dart';
import 'package:mianyang_quiz/widgets/max_width_box.dart';

class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.message});

  /// 可选的说明文案；不传就只显示等待动画（短请求别写废话）。
  final String? message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: MaxWidthBox(
        alignment: Alignment.center,
        child: Padding(
          padding: EdgeInsets.all(AppMetrics.gapXl.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLottie(
                key: const ValueKey('loading-lottie'),
                asset: AppAnimations.waiting,
                width: 120.r,
                height: 52.r,
              ),
              if (message != null) ...[
                SizedBox(height: AppMetrics.gapLg.r),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption(context)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
