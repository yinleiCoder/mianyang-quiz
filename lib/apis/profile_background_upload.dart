// 「我的」页背景图直传（0156）：签名 → 直传 → 返回对象 key。
//
// 为什么是 extension 而不是 OssUploadService 的方法：那个文件已经贴着
// AGENTS.md 的 200 行红线；背景上传只在个人资料页用到，独立成文件也更好找。
//
// **临时兼容（2026-12-01）**：网页端还没部署 `profile_background` 用途时，
// 线上签名接口返回 400「未知的用途类型」（实测 myquiz.cn 仍如此）。
// 这时退回已有的 `avatar` 用途（≤5MB，key 落 `avatars/…`）——0156 的写库函数
// 只校验长度、不校验前缀，展示也按 key 拼地址，所以功能可用。
// 网页端部署后新上传会回到 `backgrounds/…`；回退分支到时可删。

import 'dart:io';

import 'package:mianyang_quiz/apis/oss_upload_service.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/utils/utils.dart';

extension ProfileBackgroundUpload on OssUploadService {
  /// 上传背景图，返回 `profiles.background_url` 要存的对象 key
  /// （新服务端是 `backgrounds/…`，旧服务端回退为 `avatars/…`）。
  /// 展示交给 `OssUrl.background`。
  Future<String> uploadBackground({
    required String filePath,
    required String contentType,
  }) async {
    try {
      final size = await File(filePath).length();
      OssSignResult result;
      try {
        result = await sign(
          purpose: OssPurpose.profileBackground,
          contentType: contentType,
          size: size,
        );
      } on ServerException catch (error) {
        if (error.message != '未知的用途类型') rethrow;
        // avatar 档的上限是 5MB（背景档是 8MB）。退回前先自己挡一道，
        // 否则用户会看到「头像图片不能超过 5MB」——文案与场景对不上。
        if (size > 5 * 1024 * 1024) {
          throw const ServerException('背景图片不能超过 5MB，请换一张小一点的图片');
        }
        result = await sign(
          purpose: OssPurpose.avatar,
          contentType: contentType,
          size: size,
        );
      }
      await uploadFile(sign: result, filePath: filePath);
      return result.objectKey;
    } catch (error) {
      throw mapError(error);
    }
  }
}
