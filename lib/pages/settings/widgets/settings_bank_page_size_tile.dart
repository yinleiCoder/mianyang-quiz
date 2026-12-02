// 设置页「题库分页数」入口。
//
// 只负责显示当前值与打开半屏；读写都在 BankPrefsStore 里（本机偏好）。

import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/widgets/widgets.dart';
import 'package:mianyang_quiz/pages/settings/widgets/bank_page_size_sheet.dart';
import 'package:provider/provider.dart';

class SettingsBankPageSizeTile extends StatelessWidget {
  const SettingsBankPageSizeTile({super.key});

  @override
  Widget build(BuildContext context) {
    final pageSize = context.select<BankPrefsStore, int>((s) => s.pageSize);

    return EntryTile(
      carded: false,
      icon: Icons.view_list_outlined,
      label: '题库分页数',
      subtitle: '题库列表每页 $pageSize 道题 · 点击调整',
      onTap: () => showBankPageSizeSheet(context),
    );
  }
}
