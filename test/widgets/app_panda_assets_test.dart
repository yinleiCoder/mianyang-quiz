// 熊猫插画的资源约束：**不能依赖 `<style>` 里的 CSS class**。
//
// flutter_svg（vector_graphics_compiler）不支持 CSS 选择器，class 里的 fill 会被
// 整只丢掉，图形按默认黑色填充 —— 2026-12-01 签到弹窗的熊猫因此是纯黑。
// 资源已在资源侧内联（tool/flatten_svg_css.mjs）；这条测试防止下次从网页端
// 直接拷回带 <style> 的版本。

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('assets/svgs 的 SVG 不使用 <style>/class（flutter_svg 不认）', () async {
    final dir = Directory('assets/svgs');
    expect(dir.existsSync(), isTrue, reason: '找不到 assets/svgs');

    final files = dir
        .listSync()
        .whereType<File>()
        .where((file) => file.path.toLowerCase().endsWith('.svg'))
        .toList();
    expect(files, isNotEmpty);

    for (final file in files) {
      final text = await file.readAsString();
      expect(
        text.contains('<style'),
        isFalse,
        reason: '${file.path} 含 <style>：flutter_svg 会忽略其中颜色',
      );
      expect(
        text.contains('class="'),
        isFalse,
        reason: '${file.path} 含 class：flutter_svg 不会套用该样式',
      );
      // 有填充色可读，才会画出彩色熊猫；全部缺失时会按默认黑色填充。
      expect(
        text.contains('fill='),
        isTrue,
        reason: '${file.path} 没有任何 fill，flutter_svg 会按黑色绘制',
      );
    }
  });
}
