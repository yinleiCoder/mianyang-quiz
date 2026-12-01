// 图片扩展名 → 服务端白名单里的 MIME（头像、个人页背景共用）。
//
// 服务端（lib/media-spec.js 的 AVATAR_TYPES / BACKGROUND_TYPES）只收
// PNG / JPEG / WebP；不认识的扩展名返回 null，调用方给一句中文提示即可。
// 抽成共用的原因：头像与背景两份选择器各写一遍 switch，迟早会漏掉 jpeg 别名。
String? imageContentTypeOf(String path) {
  final dot = path.lastIndexOf('.');
  if (dot < 0) return null;
  return switch (path.substring(dot + 1).toLowerCase()) {
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'webp' => 'image/webp',
    _ => null,
  };
}
