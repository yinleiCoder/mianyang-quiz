# Flutter 客户端 API 清单（Apifox 导入版）

把移动端 Flutter 客户端（`mianyang_quiz/`）实际调用的全部接口整理成一份标准 **OpenAPI 3.0** 文档，供 Apifox 直接导入。

| 文件 | 说明 |
|---|---|
| `flutter-api.openapi.json` | 生成物，**导入 Apifox 用的就是它**（77 个接口） |
| `generate-openapi.mjs` | 生成脚本；接口清单的真源，改完重跑即可 |

覆盖范围（2026-12-10 盘点）：

- **58 个 Supabase RPC**：`POST /rest/v1/rpc/<name>`，全部写操作与大部分聚合读。
- **11 张表 / 视图的只读查询**：`GET /rest/v1/<table>`（客户端对表没有 INSERT/UPDATE/DELETE 权限）。
- **Supabase GoTrue 鉴权 4 个**：密码登录/刷新令牌、注册、登出、改密码。
- **网页端 `/api/oss/sign`**：OSS 直传签名（Bearer 鉴权）。
- **阿里云 OSS 3 个**：预签名 multipart 直传、`client/latest.json` 更新清单、媒体公开读取。
- 客户端**没有** Supabase Storage / Realtime / Edge Functions；媒体一律走阿里云 OSS。

---

## 一、导入 Apifox

1. Apifox → 项目 → **导入数据** → 选 **OpenAPI / Swagger**。
2. 选 `flutter-api.openapi.json`，导入模式选「**覆盖**」或「**新建接口**」均可；接口会按 `tags` 自动分成中文目录（练习 / 考试 / 数据表（PostgREST）/ …）。
3. 导入后检查 **环境变量**。文件里用 OpenAPI Server Variables 声明了随环境变化的部分；若 Apifox 没有自动生成，请手动创建下表中的变量。

| 变量 | 生产值 | 说明 |
|---|---|---|
| `supabaseHost` | `api.myquiz.cn` | Supabase 域名（不带协议）。开发环境可换成 `<project-ref>.supabase.co`；`api.myquiz.cn` 是 Cloudflare 反代 |
| `apiBaseUrl` | `https://myquiz.cn` | 网页端地址（本地联调 `http://localhost:3000`） |
| `ossHost` | `mianyang-question-bank.oss-cn-chengdu.aliyuncs.com` | OSS 公网域名（不带协议） |
| `ossUploadUrl` | `https://mianyang-question-bank.oss-cn-chengdu.aliyuncs.com` | **动态**：以 `POST /api/oss/sign` 返回的 `uploadUrl` 为准，重新取签名后整体替换 |
| `apikey` | `sb_publishable_…` | 从客户端 `config/dev.json` 取（该文件被 gitignore，不要提交） |
| `accessToken` | 登录后由脚本写入 | 见下一节 |

## 二、鉴权怎么配

除登录 / 注册 / 自助重置密码这类匿名接口外，所有 RPC 与表查询都要同时带两个头：

```
apikey: {{apikey}}
Authorization: Bearer {{accessToken}}
```

登录（`POST /auth/v1/token?grant_type=password`）、注册（`/auth/v1/signup`）与
`rpc/self_reset_password` 只需要 `apikey`，不需要 Bearer——文档里已按接口分别声明。

1. 在 Apifox 的「鉴权」里给 Supabase 目录配置：
   - **API Key**：header 名 `apikey`，值 `{{apikey}}`；
   - **Bearer Token**：值 `{{accessToken}}`。
2. 调一次「登录 / 刷新令牌」：`grant_type=password`，body 为
   ```json
   { "email": "13800138000@phone.myquiz.cn", "password": "你的密码" }
   ```
   手机号先归一成 11 位，再拼 `@phone.myquiz.cn`（与网页端同一口径）。
3. 在该接口的 **后置操作**里加一段脚本，把令牌写进环境变量（Apifox 兼容 Postman 脚本）：
   ```js
   const body = pm.response.json()
   pm.environment.set('accessToken', body.access_token)
   pm.environment.set('refreshToken', body.refresh_token)
   ```
4. 之后所有接口直接跑。访问令牌 1 小时过期；过期后重跑登录，或调
   `POST /auth/v1/token?grant_type=refresh_token`（body `{ "refresh_token": "…" }`）。

> Flutter 客户端自身在收到 401 时会自动刷新并重放一次，Apifox 不复制这套逻辑，需要手动刷新。

## 三、PostgREST 表查询的写法

「数据表（PostgREST）」目录下是 11 个 `GET /rest/v1/<表>`，参数值是 PostgREST 的过滤表达式，不是普通查询参数：

| 参数示例 | 含义 |
|---|---|
| `user_id=eq.<uuid>` | 等于 |
| `question.course_node_id=in.(<uuid>,<uuid>)` | 属于集合（内嵌资源过滤） |
| `search_text=ilike.*网络*` | 模糊匹配 |
| `order=created_at.desc` | 排序 |
| `limit=20&offset=0` | 分页 |

两个特殊请求头已在对应接口里列为可选参数：

- `Prefer: count=exact` —— 响应头 `Content-Range` 给出总数（题库/资料分页用）。
- `Accept: application/vnd.pgrst.object+json` —— `.maybeSingle()` 语义，返回单个对象而不是数组。

`select` 里的外键 hint 必须逐字保留：

- 题库列表：`questions!question_versions_question_id_fkey`（questions ↔ question_versions 是双外键，不带会 300）；
- 题目详情：`!fk_questions_current_version`（方向相反，不能混用）。

## 四、RPC 的通用约定

- 全部是 `POST /rest/v1/rpc/<函数名>`，body 直接是参数对象（键以 `p_` 开头）。
- 写操作**只走 RPC**：客户端对业务表只有 SELECT 权限（RLS + revoke）。
- 作答形状见 `components.schemas.SubmittedAnswer`（`choice` / `tf` / `blank` / `text` / `composite` / `unknown`）；复合题的主观子题是 `{"mastered": true}`，**没有 type 键**。练习与考试共用这套形状。
- 兼容性降级：`PGRST202` / `42883` 表示服务端还没执行对应迁移，客户端会退回旧路径（例如批量交卷退回逐题提交、设备注册静默跳过）；`PT409` 是业务冲突，客户端不重试。
- 错误体统一为 `{ code, details, hint, message }`；`message` 多为可直接展示的中文。

## 五、没有收录的地址（不是 App 调用的 API）

以下都是浏览器 / WebView / 系统分享的 link-out，不建接口：

- 分享链接 `https://myquiz.cn/bank/<questionId>`、下载页 `/download` 与 `/download/apk`、原理动画 `/showcase/scheduler`；
- AI 答疑页 `https://metaso.cn/`（WebView）、作者主页 `https://yinleilei.cn`、官网 `https://myquiz.cn`；
- Sentry 崩溃上报（`SENTRY_DSN`，第三方遥测，未配置时整个链路关闭）。

## 六、维护

接口清单的真源是 `generate-openapi.mjs` 里的 `RPC_ENDPOINTS` / `TABLES`。客户端新增或删除 RPC 后：

```bash
cd mianyang_quiz

# 只校验：从 lib/apis/*.dart 里抓取所有 .rpc(...) 函数名，与清单比对
node api/generate-openapi.mjs --check

# 重新生成 flutter-api.openapi.json
node api/generate-openapi.mjs
```

`--check` 在名字对不上时非零退出，可直接放进 CI。参数名请在对应仓储文件（`lib/apis/*.dart`）里核对后再改清单。
