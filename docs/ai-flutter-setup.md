# AI + Flutter 开发配置（客户端无关）

依据官方文档：
[Get started developing with AI](https://docs.flutter.dev/ai/get-started)、
[How Flutter AI tools work](https://docs.flutter.dev/ai/tools)、
[Package skills](https://dart.dev/ai/package-skills)。

本项目按**客户端无关**路径接入：技能落在 `.agents/skills/`，任何支持 Agent Skills 规范
或 MCP 的助手（Antigravity / Claude Code / Cursor / Codex / Copilot / 其他）都能用同一份配置。
项目侧的约束写在 `AGENTS.md` 第十二节，**与官方技能冲突时一律以 `AGENTS.md` 为准**。

---

## 一、Agent skills（已装）

落点：`mianyang_quiz/.agents/skills/`

```powershell
cd D:\FullStackProjects\mianyang-question-bank\mianyang_quiz
npx --yes skills add flutter/agent-plugins --skill '*' --agent universal --yes
npx --yes skills add dart-lang/skills      --skill '*' --agent universal --yes
```

（PowerShell 执行策略禁用 `npx.ps1` 时，用 `npx.cmd`。）

### 已安装（21 个）

- `flutter-*`（6 个，来自 `flutter/agent-plugins`）：
  `flutter-add-integration-test`、`flutter-add-widget-preview`、`flutter-add-widget-test`、
  `flutter-build-responsive-layout`、`flutter-fix-layout-issues`、`flutter-setup-declarative-routing`
- `dart-*`（15 个，来自 `dart-lang/skills`）：
  `dart-add-unit-test`、`dart-build-cli-app`、`dart-collect-coverage`、`dart-fix-runtime-errors`、
  `dart-generate-test-mocks`、`dart-migrate-to-checks-package`、`dart-resolve-package-conflicts`、
  `dart-run-static-analysis`、`dart-setup-ffi-assets`、`dart-use-doc-examples`、`dart-use-ffigen`、
  `dart-use-path-package`、`dart-use-pattern-matching`、`dart-use-primary-constructors`、
  `dart-write-documentation`

### 刻意剔除（4 个）

`flutter-apply-architecture-best-practices`（与「不使用 MVVM」冲突）、
`flutter-use-http-package`（项目走 dio + supabase_flutter）、
`flutter-implement-json-serialization`（项目用 freezed / json_serializable）、
`flutter-setup-localization`（单语中文）。

⚠ 这 4 个是**装完再删**的；重跑 `--skill '*'` 会装回来，记得再删。
正式移除用 `npx --yes skills remove <名字…>`——它会同时清掉目录与 `skills-lock.json`
里的记录（现在锁文件与磁盘一致，都是 21 个）。

### 锁文件

`skills-lock.json` 记录每个技能的来源仓库、commit 与内容哈希，随仓库一起提交；
换机器执行 `npx --yes skills install` 即可原样恢复。

### 版本口径

两个仓库都带 `dart-*` 副本，其中 4 个版本不同
（`dart-migrate-to-checks-package`、`dart-use-doc-examples`、`dart-use-path-package`、
`dart-use-pattern-matching`）。安装顺序是「先 flutter、后 dart-lang」，
**最终生效的是 `dart-lang/skills` 那一版**（已用 blob sha 核对）。

---

## 二、Agent rules

官方 rules 仓库（`flutter/agent-plugins/rules`）目前只有 `flutter-hot-reload.md` 一条。
本项目**不整段照抄**——需要时先按 `AGENTS.md` 的六条硬约束校正再用
（`material_ui` 包、禁 MVVM、组件拆分、字重 400/700、写操作走 RPC、配置不入库）。

---

## 三、MCP（客户端侧配置，不随仓库提交）

### Dart 与 Flutter MCP server（本地，stdio）

能力：静态分析与诊断、符号解析、运行时自省、pub 搜索与依赖管理、跑测试、`dart format`。

通用写法（多数 MCP 客户端）：

```json
{
  "mcpServers": {
    "dart": {
      "command": "dart",
      "args": ["mcp-server"]
    }
  }
}
```

GitHub Copilot（VS Code，`.vscode/mcp.json`，需先启用 MCP 扩展）：

```json
{
  "servers": {
    "dart": {
      "command": "dart",
      "args": ["mcp-server"]
    }
  }
}
```

前置条件：`dart` 在 PATH 上（本机 `E:\flutter\bin\dart.bat`）。

### Developer Knowledge MCP server（可选，远程）

给助手检索官方文档（docs.flutter.dev / dart.dev / API 参考）的能力，
按 [官方配置说明](https://developers.google.com/knowledge/mcp#configure-ide) 接入，
并建议一并安装 `retrieving-developer-knowledge` 技能。

---

## 四、Package skills

```powershell
dart run skills@ get --all     # 扫描 pubspec 直接依赖里带 skills/ 的包
dart run skills@ list          # 查看已装
dart run skills@ prune         # 清掉已不在依赖里的技能
```

**当前扫描结果为空**：本项目的直接依赖里没有带 `skills/` 目录的包，
所以没有生成 `.config/dart_skills/`。以后装了带技能的包再跑一次即可。

---

## 五、验证清单

```powershell
dart run skills@ list                  # package skills（当前应为空）
dart analyze                           # 静态分析无新增问题
dart run tool/check_architecture.dart  # 架构守卫
```

- 确认 `.agents/skills/` 里**没有**上面 4 个被剔除的技能；
- 确认 `dart-*` 是 `dart-lang/skills` 那一版；
- 客户端里 `dart mcp-server` 能连上（让它跑一次 analyze / format 试试）。

---

## 六、注意事项

- 技能文件带**完整 agent 权限**（安装器会提示），用之前先读 `SKILL.md` 与 `examples/`。
- 技能里的示例代码是通用写法，**不一定符合本项目硬约束**（尤其 `material_ui` 包与 go_router 18）。
- MCP 配置在客户端侧，换客户端要重新配；仓库里只保留这份说明。
