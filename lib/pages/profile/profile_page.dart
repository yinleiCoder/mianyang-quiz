// 个人资料页。
//
// 职责：读 AuthStore 显示档案（头像/姓名/邮箱/学校/身份），并按
// 「学习与成长 / 账号与身份 / 支持与工具 / 安全与退出」给出入口。
//
// 2026-12-01 改版（用户要求）：
//   · 整页 CustomScrollView；用户资料进 SliverAppBar，无卡片、全宽、黑渐变压字；
//   · 背景图可由用户上传（image_picker → OSS backgrounds/ → profiles.background_url，0156）；
//   · 原来的 ListView 内容拆到 profile_content_slivers.dart，保证本文件 ≤200 行。
//
// 学校名要单独查一次 schools：档案里只有 school_id，没有校名。
// 查不到时不阻塞整页——学校名只是锦上添花，用来拦住用户看资料就本末倒置了。

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/router/router.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/pages/profile/widgets/confirm_dialog.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_background_picker.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_content_slivers.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_loading_scaffold.dart';
import 'package:mianyang_quiz/pages/profile/widgets/profile_sliver_header.dart';
import 'package:provider/provider.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  /// 头部用它算折叠进度（收起后 AppBar 换背景色、显示用户名，见 profile_sliver_header）。
  final ScrollController _scrollController = ScrollController();
  List<School> _schools = const [];
  bool _requesting = false;
  bool _backgroundUploading = false;
  String? _localBackgroundPath;

  @override
  void initState() {
    super.initState();
    _loadSchools();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSchools() async {
    try {
      // 不过滤启用状态：停用学校的名字仍要能显示（老档案里可能还挂着它）。
      final schools = await context.read<UserRepository>().fetchSchools(
        onlyActive: false,
      );
      if (!mounted) return;
      setState(() => _schools = schools);
    } on AppException catch (error) {
      // 校名只是加分项，失败就不显示；档案来自 AuthStore，整页照常可用。
      debugPrint('学校列表加载失败：${error.message}');
    }
  }

  String? _schoolName(String? id) {
    if (id == null) return null;
    for (final school in _schools) {
      if (school.id == id) return school.name;
    }
    return null;
  }

  Future<void> _requestTeacher() async {
    final confirmed = await confirmAction(
      context,
      title: '申请教师身份？',
      message: '提交后由学校管理员审核，审核期间可以正常刷题。',
      confirmLabel: '提交申请',
    );
    if (!confirmed) return;
    if (!mounted) return;

    setState(() => _requesting = true);
    try {
      await context.read<UserRepository>().requestTeacherIdentity();
      if (!mounted) return;
      await context.read<AuthStore>().refreshProfile();
      if (!mounted) return;
      _toast('申请已提交，等待学校管理员审核');
    } on AppException catch (error) {
      if (!mounted) return;
      _toast(error.message);
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  Future<void> _pickBackground() async {
    if (_backgroundUploading) return;
    setState(() => _backgroundUploading = true);
    try {
      final upload = await pickAndUploadProfileBackground(
        context,
        onError: _toast,
      );
      if (upload == null || !mounted) return;
      // 先本地预览，再写库；上传成功但写库失败时旧背景仍保留，提示错误即可。
      setState(() => _localBackgroundPath = upload.path);
      await context
          .read<ProfileBackgroundRepository>()
          .updateProfileBackground(backgroundUrl: upload.key);
      if (!mounted) return;
      await context.read<AuthStore>().refreshProfile();
      if (!mounted) return;
      _toast('背景已更新');
    } on AppException catch (error) {
      if (!mounted) return;
      // 写库失败：本地预览要退回服务端仍在用的旧背景，避免"看着换了、其实没存"。
      setState(() => _localBackgroundPath = null);
      _toast(error.message);
    } finally {
      if (mounted) setState(() => _backgroundUploading = false);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await confirmAction(
      context,
      title: '退出登录？',
      message: '退出后需要重新输入邮箱和密码。',
      confirmLabel: '退出登录',
      danger: true,
    );
    if (!confirmed) return;
    if (!mounted) return;

    try {
      await context.read<AuthStore>().signOut();
      if (!mounted) return;
      // 打卡数据是**按账号**的：不清的话，下一个人当天登录会直接看到上一个人的
      // 连续天数（recordToday 还会因为"今天已记过"而跳过请求）。看板同理。
      context.read<CheckinStore>().clear();
      context.read<DashboardStore>().clear();
      context.go(AppRoutes.loginPath);
    } on AppException catch (error) {
      if (!mounted) return;
      _toast(error.message);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _openSettings() => safePush(context, AppRoutes.settingsPath);

  @override
  Widget build(BuildContext context) {
    // select 而不是 watch：AuthStore 每次登录/登出/保存资料都会通知两次
    // （_busy 置位一次、复位一次）。watch 整店会让整张资料页跟着重建，
    // 而这里真正依赖的只有 profile 本身。
    final profile = context.select<AuthStore, Profile?>((auth) => auth.profile);

    if (profile == null) {
      return ProfileLoadingScaffold(onSettings: _openSettings);
    }

    return Scaffold(
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          ProfileSliverHeader(
            profile: profile,
            schoolName: _schoolName(profile.schoolId),
            localBackgroundPath: _localBackgroundPath,
            uploading: _backgroundUploading,
            onPickBackground: _pickBackground,
            onSettings: _openSettings,
            controller: _scrollController,
          ),
          ProfileContentSlivers(
            profile: profile,
            requesting: _requesting,
            onRequestTeacher: _requestTeacher,
            onSignOut: _signOut,
          ),
        ],
      ),
    );
  }
}
