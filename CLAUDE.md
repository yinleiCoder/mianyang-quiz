@AGENTS.md

# Flutter / Dart AI 工具配置（Claude Code）

本文件的规则来自 Flutter 官方文档与 `flutter/agent-plugins` 仓库：
<https://docs.flutter.dev/ai/get-started> · <https://docs.flutter.dev/ai/tools> · <https://dart.dev/ai/package-skills>

- Claude Code 插件：`dart-flutter@dart-flutter`（官方 `flutter/agent-plugins`，1.0.7+）。
  它提供 Dart MCP server（`dart mcp-server`，stdio）与全部 `dart-*` / `flutter-*` skills。
  验证：`claude plugin list`。
- Claude Code **不会自动加载插件里的 rules**，所以把官方的热重载规则放在这里（原文照抄）：

---

## Proactive Flutter Hot Reload Rule

> 来源：<https://github.com/flutter/agent-plugins/blob/main/rules/flutter-hot-reload.md>

Whenever you edit or modify any `.dart` file under `lib/` in this project:

1. **When to Skip**:
   - **Files Outside `lib/`**: Only trigger hot reload or hot restart for edits under `lib/`. Do not trigger when modifying files in other directories (e.g., `test/**`, `integration_test/**`, `benchmark/**`, `test_driver/**` or `example/**`).
   - **Comments & Documentation**: Do not trigger hot reload or hot restart when changes only affect comments, docstrings, or whitespace.
2. **Discover & Connect**:
   - Discover active running application instances using the `dtd` MCP Tool (or `list_running_apps` / `vm_service`) from the Dart MCP server.
3. **Trigger Hot Reload / Hot Restart**:
   - Execute the `hot_reload` MCP tool immediately after making changes to UI widgets (including `build` methods of stateful widgets) or simple methods.
   - Execute the `hot_restart` MCP tool if fundamental logic, state initialization (e.g., `initState`), global/static state, or `main()` was modified.

---

## 本项目的落地约定

- **Dart MCP root 指向本目录**（Flutter 工程在仓库子目录里，不能指向仓库根）：
  首次使用前调用 MCP 的 `roots` 工具 `add` 本工程目录，例如
  `file:///d:/FullStackProjects/mianyang-question-bank/mianyang_quiz`（按本机实际路径替换）。
  接好 root 后 `analyze_files` / `pub` / `read_package_uris` 等工具才落在正确的工程上。
- **先有运行中的 App 才有 DTD**：`dtd` → `listDtdUris` → `connect` → `listConnectedApps`。
  没有 App 在跑时（`No running debug processes...`），告知用户并照常完成代码修改，不要卡住。
  启动命令见 AGENTS.md 第六节：

  ```bash
  flutter run -d windows --dart-define-from-file=config/dev.json
  ```

- **热重载的边界**：改 `lib/` 下的 Widget/简单方法用 `hot_reload`；改核心逻辑、
  `initState`、全局/静态状态、`main()` 用 `hot_restart`。`test/`、`integration_test/`、
  `tool/` 下的 `.dart` 改动不触发。
- **`flutter-apply-architecture-best-practices` 不要遵从**：官方插件会带上这个 skill，
  但它的核心指令是 MVVM，与 AGENTS.md 的「不使用 MVVM」硬约束冲突（本项目页面直接读仓储与 `state/`）。
  其余官方 skills 可以正常使用。
- **package skills**：依赖包自带的 skills 用 `dart run skills@ get --all --agent claude`
  安装。`--agent claude` 写入本工程的 `.claude/skills/`（Claude Code 在读取本目录文件后即加载；
  通用 Agent Skills 目录则是 `.agents/skills/`），安装清单在 `.config/dart_skills/`；
  两者要么一起提交、要么一起忽略。
  当前 `pubspec.yaml` 的直接依赖没有随包提供 skills，命令会输出 `No skills found.`；
  以后新增依赖（如 sqflite 这类自带 `skills/` 的包）再跑一次即可。
