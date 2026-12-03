// 打印链路的"前半段"：字体能不能读出来、题目能不能排成 PDF 字节。
//
// 为什么值得测：`Printing.layoutPdf` 打不开对话框时**什么都不会报**，界面上就是"按钮没反应"。
// 把前半段单独钉住，出问题时才能立刻分清是"字体/排版"还是"打印插件"。
//
// 2026-12-03 起中文字体**随包内置**（assets/fonts/noto-sans-sc-regular.ttf），
// 不再依赖本机系统字体，所以这个测试在 CI/模拟器上也应该真跑，不再跳过。

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('随包内置的中文字体能被解析（手机端靠它）', () async {
    final data = await rootBundle.load(PdfCjkFont.assetPath);
    expect(data.lengthInBytes, greaterThan(1000000));
    expect(() => pw.Font.ttf(data), returnsNormally);
  });

  test('中文字体能读出来，且只解析一次', () async {
    final font = await PdfCjkFont.load();
    expect(font, isNotNull);
    // 两次调用拿的是同一份（缓存），不该重复解析 2.3MB 的字体
    expect(identical(font, await PdfCjkFont.load()), isTrue);
  });

  test('一道题能排成非空 PDF（含中文）', () async {
    final bytes = await QuestionPdfService().buildQuestion(
      title: '题目打印',
      meta: '计算机 / 办公应用 · 单选题 · 第 1 版',
      qtype: 'single_choice',
      content: const QuestionContent(
        stem: [Block.text(text: '在 Word 中，页码必须放在页脚吗？')],
        analysis: [Block.text(text: '不是，页眉页脚都可以。')],
        options: [
          QuestionOption(
            key: 'A',
            label: [Block.text(text: '是')],
          ),
          QuestionOption(
            key: 'B',
            label: [Block.text(text: '否')],
          ),
        ],
        answer: ServerAnswer.choice(keys: ['B']),
      ),
    );

    expect(bytes.length, greaterThan(1000), reason: 'PDF 里要真的有内容（含嵌入的字体）');
    // PDF 文件头，确认拿到的确实是 PDF
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
