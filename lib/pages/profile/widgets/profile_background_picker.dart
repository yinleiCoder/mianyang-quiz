// 「我的」页背景图：选图 → 校验 → 直传 OSS。
//
// 与 AvatarPickerField 同一套路，但**没有保存按钮**：选中即上传，随后由页面写
// profiles.background_url（update_own_profile_background）。失败时只回调一句中文，
// 旧背景不动。
//
// 返回 null 表示用户取消、格式不支持或上传失败；成功时 returned record 里
// key 是写库的对象 key，path 是本地文件（立即预览用）。

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:provider/provider.dart';

typedef ProfileBackgroundUpload = ({String key, String path});

Future<ProfileBackgroundUpload?> pickAndUploadProfileBackground(
  BuildContext context, {
  required ValueChanged<String> onError,
}) async {
  final picked = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    // 背景是横图，给到 2048 已足够 2x 屏；再大只是多耗一次流量。
    maxWidth: 2048,
    maxHeight: 2048,
    imageQuality: 88,
  );
  if (picked == null) return null; // 用户取消，不是错误
  if (!context.mounted) return null;

  final contentType = imageContentTypeOf(picked.path);
  if (contentType == null) {
    onError('只支持 PNG / JPG / WebP 图片');
    return null;
  }

  try {
    final key = await context.read<OssUploadService>().uploadBackground(
      filePath: picked.path,
      contentType: contentType,
    );
    if (!context.mounted) return null;
    return (key: key, path: picked.path);
  } on AppException catch (error) {
    onError(error.message);
    return null;
  } catch (_) {
    onError('背景上传失败，请稍后再试');
    return null;
  }
}
