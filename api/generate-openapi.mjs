#!/usr/bin/env node
/**
 * 生成 Flutter 客户端全量 API 的 OpenAPI 3.0 描述（供 Apifox 导入）。
 *
 * 用法：
 *   node api/generate-openapi.mjs           # 生成 flutter-api.openapi.json
 *   node api/generate-openapi.mjs --check   # 只校验 Dart 源码里的 RPC 名与本清单一致
 *
 * 清单真源是本文件的 RPC_ENDPOINTS / TABLES；新增接口后改这里再重跑。
 * 参数名与 lib/apis/*.dart 的 params 字面量逐一核对过（2026-12-10）。
 */

import { readFileSync, writeFileSync, readdirSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const HERE = dirname(fileURLToPath(import.meta.url))
const CLIENT_ROOT = join(HERE, '..')
const OUT_FILE = join(HERE, 'flutter-api.openapi.json')

const EXAMPLE_UUID = '00000000-0000-0000-0000-000000000000'
const QUESTION_TYPES = [
  'single_choice',
  'multiple_choice',
  'true_false',
  'fill_blank',
  'short_answer',
  'composite',
]
const PRACTICE_SOURCES = ['all', 'wrong', 'favorites']

// ---------------------------------------------------------------------------
// 参数与 schema 工具
// ---------------------------------------------------------------------------

/** 参数描述：kind 可以是内置类型名、或直接给一段 OpenAPI schema。 */
const P = (kind, desc, opts = {}) => ({ kind, desc, ...opts })

function schemaOf(kind, opts = {}) {
  let schema
  switch (kind) {
    case 'uuid':
      schema = { type: 'string', format: 'uuid' }
      break
    case 'string':
      schema = { type: 'string' }
      break
    case 'int':
      schema = { type: 'integer' }
      break
    case 'bool':
      schema = { type: 'boolean' }
      break
    case 'object':
      schema = { type: 'object', additionalProperties: true }
      break
    case 'uuid[]':
      schema = { type: 'array', items: { type: 'string', format: 'uuid' } }
      break
    case 'string[]':
      schema = {
        type: 'array',
        items: opts.enum ? { type: 'string', enum: opts.enum } : { type: 'string' },
      }
      break
    case 'int[]':
      schema = { type: 'array', items: { type: 'integer' } }
      break
    default:
      if (kind && typeof kind === 'object') schema = kind
      else throw new Error(`未知的参数类型: ${kind}`)
  }
  if (opts.enum && kind === 'string') schema = { ...schema, enum: opts.enum }
  if (opts.nullable) schema = { ...schema, nullable: true }
  return schema
}

function exampleOf(param) {
  if (param.ex !== undefined) return param.ex
  switch (param.kind) {
    case 'uuid':
      return EXAMPLE_UUID
    case 'string':
      return param.enum ? param.enum[0] : '示例文本'
    case 'int':
      return 1
    case 'bool':
      return false
    case 'object':
      return {}
    case 'uuid[]':
      return [EXAMPLE_UUID]
    case 'string[]':
      return param.enum ? [param.enum[0]] : ['示例文本']
    case 'int[]':
      return [1]
    default:
      return null
  }
}

function buildBody(params) {
  const properties = {}
  const required = []
  const example = {}
  for (const [name, param] of Object.entries(params)) {
    let schema = schemaOf(param.kind, param)
    // OAS 3.0 的 Reference Object 不能带兄弟字段；把 $ref 包进 allOf 后再挂 description。
    if (schema.$ref) schema = { allOf: [schema] }
    properties[name] = { ...schema, description: param.desc }
    if (param.required) required.push(name)
    example[name] = exampleOf(param)
  }
  const schema = { type: 'object', properties }
  if (required.length) schema.required = required
  return { schema, example }
}

function successResponse(entry) {
  const response = entry.response || { kind: 'object' }
  const desc = response.desc || '成功'
  const json = (schema) => ({ 'application/json': { schema } })
  switch (response.kind) {
    case 'bool':
      return { description: desc, content: json({ type: 'boolean' }) }
    case 'int':
      return { description: desc, content: json({ type: 'integer' }) }
    case 'string':
      return { description: desc, content: json({ type: 'string' }) }
    case 'array':
      return {
        description: desc,
        content: json({ type: 'array', items: { type: 'object', additionalProperties: true } }),
      }
    case 'void':
      return { description: desc }
    default:
      return { description: desc, content: json({ type: 'object', additionalProperties: true }) }
  }
}

// ---------------------------------------------------------------------------
// 共享 schema / 响应
// ---------------------------------------------------------------------------

const SCHEMAS = {
  PostgrestError: {
    type: 'object',
    properties: {
      code: { type: 'string', description: 'PostgreSQL / PostgREST 错误码（如 PGRST202、42883、42501）' },
      details: { type: 'string', nullable: true },
      hint: { type: 'string', nullable: true },
      message: { type: 'string', description: '错误文案；客户端 mapError 会原样展示' },
    },
  },
  ChoiceAnswer: {
    type: 'object',
    required: ['type', 'keys'],
    properties: {
      type: { type: 'string', enum: ['choice'] },
      keys: { type: 'array', items: { type: 'string' }, description: '原始选项 key（A/B/C…），不是乱序后的显示字母' },
    },
  },
  TrueFalseAnswer: {
    type: 'object',
    required: ['type', 'value'],
    properties: {
      type: { type: 'string', enum: ['tf'] },
      value: { type: 'boolean' },
    },
  },
  BlankAnswer: {
    type: 'object',
    required: ['type', 'values'],
    properties: {
      type: { type: 'string', enum: ['blank'] },
      values: { type: 'array', items: { type: 'string' }, description: '按空的顺序，一空一项' },
    },
  },
  PracticeTextAnswer: {
    type: 'object',
    description: '练习主观题：只带一个标记，不带正文；是否掌握走 p_self_mastered',
    required: ['type'],
    additionalProperties: false,
    properties: {
      type: { type: 'string', enum: ['text'] },
    },
  },
  EssayAnswer: {
    type: 'object',
    description: '考试主观题：学生的原文，阅卷页读 answer.text',
    required: ['type', 'text'],
    properties: {
      type: { type: 'string', enum: ['text'] },
      text: { type: 'string' },
    },
  },
  SubMasteredAnswer: {
    type: 'object',
    description: '复合题里的主观子题自评：**没有 type 键**，与 SQL 的 ->> mastered 对应',
    required: ['mastered'],
    properties: {
      mastered: { type: 'boolean' },
    },
  },
  CompositeAnswer: {
    type: 'object',
    required: ['type', 'subs'],
    properties: {
      type: { type: 'string', enum: ['composite'] },
      subs: {
        type: 'array',
        description: '与 content.sub 同序；缺项按空作答处理',
        items: { $ref: '#/components/schemas/SubmittedAnswer' },
      },
    },
  },
  UnknownAnswer: {
    type: 'object',
    description: '「不会」：计一次作答且判错，计入统计',
    required: ['type'],
    properties: {
      type: { type: 'string', enum: ['unknown'] },
    },
  },
  SubmittedAnswer: {
    oneOf: [
      { $ref: '#/components/schemas/ChoiceAnswer' },
      { $ref: '#/components/schemas/TrueFalseAnswer' },
      { $ref: '#/components/schemas/BlankAnswer' },
      { $ref: '#/components/schemas/PracticeTextAnswer' },
      { $ref: '#/components/schemas/EssayAnswer' },
      { $ref: '#/components/schemas/SubMasteredAnswer' },
      { $ref: '#/components/schemas/CompositeAnswer' },
      { $ref: '#/components/schemas/UnknownAnswer' },
    ],
    description: '练习与考试共用的作答形状（0029 的 grade_answer 定义）。写错的表现是「提交成功但永远判错」。',
  },
  BulkPracticeAnswer: {
    type: 'object',
    required: ['question_id', 'answer'],
    properties: {
      question_id: { type: 'string', format: 'uuid' },
      answer: { $ref: '#/components/schemas/SubmittedAnswer' },
      duration_ms: { type: 'integer', description: '本题用时（毫秒）' },
      self_mastered: { type: 'boolean', nullable: true, description: '主观题自评；非主观题可省略' },
    },
  },
  ExamAnswerItem: {
    type: 'object',
    required: ['paper_item_id', 'answer'],
    properties: {
      paper_item_id: { type: 'string', format: 'uuid', description: '卷内题项 id（paper_items.id），不是 question_id' },
      answer: { $ref: '#/components/schemas/SubmittedAnswer' },
    },
  },
  AuthSession: {
    type: 'object',
    properties: {
      access_token: { type: 'string', description: 'JWT；后续请求放 Authorization: Bearer <token>' },
      token_type: { type: 'string', example: 'bearer' },
      expires_in: { type: 'integer', example: 3600 },
      expires_at: { type: 'integer', description: 'Unix 时间戳（秒）' },
      refresh_token: { type: 'string', description: '一次性刷新令牌；刷新后换新' },
      user: { type: 'object', additionalProperties: true, description: 'GoTrue 用户对象' },
    },
  },
  OssSignRequest: {
    type: 'object',
    required: ['purpose', 'contentType', 'size'],
    properties: {
      purpose: {
        type: 'string',
        enum: ['question_media', 'avatar', 'profile_background', 'material'],
        description: '上传用途；material 只有教师可用，客户端当前不传',
      },
      contentType: { type: 'string', description: '精确 mime（如 image/png）；必须与服务端白名单一致' },
      size: { type: 'integer', description: '文件字节数；服务端按用途校验上限' },
    },
  },
  OssSignResponse: {
    type: 'object',
    properties: {
      uploadUrl: { type: 'string', description: 'OSS 桶根地址，直接 POST 到这里' },
      bucket: { type: 'string' },
      fields: {
        type: 'object',
        additionalProperties: { type: 'string' },
        description: 'multipart 表单字段（key/policy/OSSAccessKeyId/signature/Content-Type/success_action_status）；顺序原样，file 最后',
      },
    },
  },
  UpdateManifest: {
    type: 'object',
    properties: {
      tag: { type: 'string', example: 'v3.0.13' },
      publishedAt: { type: 'string', nullable: true },
      assets: {
        type: 'array',
        items: {
          type: 'object',
          properties: {
            name: { type: 'string', example: 'mianyang_quiz-android.apk' },
            size: { type: 'integer' },
            sha256: { type: 'string' },
            url: { type: 'string', nullable: true },
          },
        },
      },
    },
  },
  ErrorBody: {
    type: 'object',
    properties: { error: { type: 'string', description: '中文错误文案，可直接给用户看' } },
  },
}

const RESPONSES = {
  BadRequest: {
    description: '请求不合法或服务端业务错误（PostgREST 错误体）',
    content: { 'application/json': { schema: { $ref: '#/components/schemas/PostgrestError' } } },
  },
  Unauthorized: {
    description: '未登录 / 令牌过期 / 无权限；Flutter 客户端收到 401 会自动刷新并重放一次',
    content: { 'application/json': { schema: { $ref: '#/components/schemas/PostgrestError' } } },
  },
}

// ---------------------------------------------------------------------------
// RPC 清单（58 个，全部 POST /rest/v1/rpc/<name>）
// ---------------------------------------------------------------------------

const RPC_ENDPOINTS = [
  // ------------------------------ 练习 ------------------------------
  {
    name: 'start_practice_session',
    tag: '练习',
    summary: '组卷并开始一次练习',
    description: [
      '按筛选条件抽题并创建练习会话（0029）。',
      '· 服务端每人同时只允许一套 active 会话，本调用会静默作废旧的 active 会话；',
      '· 返回 status=nothing_due 表示今天该练的都练过了（不建会话），可带 p_allow_same_day=true 再调一次「仍然加练」；',
      '· 筛选条件只在 p_source=all 时生效；p_difficulties 不要传空数组（= any(\'{}\') 恒为假，一道题都挑不出来）；',
      '· p_limit 服务端限制 1~100。',
    ].join('\n'),
    params: {
      p_node_id: P('uuid', '科目/专业/课程节点 id（服务端按整棵子树展开）', { nullable: true }),
      p_qtypes: P('string[]', '题型（线格式字符串，不是枚举名）', { enum: QUESTION_TYPES, nullable: true }),
      p_difficulties: P('int[]', '难度数组（1 易 / 2 中 / 3 难）；不要传空数组', { nullable: true, ex: [2] }),
      p_tag_id: P('uuid', '知识点标签 id', { nullable: true }),
      p_keyword: P('string', '题干关键词（服务端已转义 % _ \\）', { nullable: true }),
      p_limit: P('int', '本次题量（1~100）', { required: true, ex: 20 }),
      p_source: P('string', '题源：all=题库筛选；wrong=错题本；favorites=收藏', {
        enum: PRACTICE_SOURCES,
        required: true,
        ex: 'all',
      }),
      p_question_ids: P('uuid[]', '指定题目 id（仅 p_source=all 时生效）', { nullable: true, ex: [] }),
      p_allow_same_day: P('bool', 'true=允许当天已练过的题再发（「仍然加练」）', { required: true, ex: false }),
    },
  },
  {
    name: 'start_sequential_practice',
    tag: '练习',
    summary: '按题库顺序开始顺序练习（教师讲练，不计入统计）',
    description: [
      '按题库列表顺序（published_at 倒序）连排，本轮从 p_offset 开始、轮大小 = p_limit（0090/0095）。',
      '该模式会话 scored=false：客户端一个答案都不提交，错题本/正确率/遗忘曲线等统计不受影响。',
    ].join('\n'),
    params: {
      p_node_id: P('uuid', '科目/专业/课程节点 id（服务端按整棵子树展开）', { nullable: true }),
      p_qtypes: P('string[]', '题型（线格式字符串）', { enum: QUESTION_TYPES, nullable: true }),
      p_difficulties: P('int[]', '难度数组（1/2/3）', { nullable: true, ex: [2] }),
      p_tag_id: P('uuid', '知识点标签 id', { nullable: true }),
      p_keyword: P('string', '题干关键词', { nullable: true }),
      p_limit: P('int', '本轮题量', { required: true, ex: 20 }),
      p_source: P('string', '题源', { enum: PRACTICE_SOURCES, required: true, ex: 'all' }),
      p_question_ids: P('uuid[]', '指定题目 id', { nullable: true, ex: [] }),
      p_offset: P('int', '本轮起点（0 起，第 N 轮 = (N-1)*limit）', { required: true, ex: 0 }),
    },
  },
  {
    name: 'get_practice_session',
    tag: '练习',
    summary: '续练：取回会话快照与已作答记录',
    description:
      '会话不存在或不属于本人时服务端直接报错。已交卷/已作废的会话照样能读，由 status 决定继续作答还是只看成绩；非 active 会话再提交会被拒。',
    params: {
      p_session_id: P('uuid', '练习会话 id', { required: true }),
    },
  },
  {
    name: 'submit_practice_answer',
    tag: '练习',
    summary: '提交单题作答（服务端判分）',
    description:
      '可改答：同一题重复提交按最后一次算、不叠加记录。p_answer 必须用 SubmittedAnswer 形状（0029 的 grade_answer 定义），手拼 map 的表现是「提交成功但永远判错」。主观题必须传 p_self_mastered。返回的 correctAnswer 对复合题是 null（答案在 content.sub[].answer）。',
    params: {
      p_session_id: P('uuid', '练习会话 id', { required: true }),
      p_question_id: P('uuid', '题目 id', { required: true }),
      p_answer: P({ $ref: '#/components/schemas/SubmittedAnswer' }, '作答 JSON（见 SubmittedAnswer）', {
        required: true,
        ex: { type: 'choice', keys: ['A'] },
      }),
      p_duration_ms: P('int', '本题用时（毫秒）', { required: true, ex: 5000 }),
      p_self_mastered: P('bool', '主观题自评是否掌握；主观题必填', { nullable: true }),
    },
  },
  {
    name: 'submit_practice_answers',
    tag: '练习',
    summary: '批量交卷（0158，一次提交整卷未提交的作答）',
    description:
      '会话级错误（不存在/不是你的/已结束）照旧 raise；单题错误写进该条结果的 error，不中断整批。服务端未执行 0158 时返回 null（PGRST202/42883），客户端应退回 submit_practice_answer 逐题串行。',
    params: {
      p_session_id: P('uuid', '练习会话 id', { required: true }),
      p_answers: P(
        { type: 'array', items: { $ref: '#/components/schemas/BulkPracticeAnswer' } },
        '待提交的作答列表（只传未提交的题）',
        {
          required: true,
          ex: [
            {
              question_id: EXAMPLE_UUID,
              answer: { type: 'choice', keys: ['A'] },
              duration_ms: 5000,
              self_mastered: null,
            },
          ],
        },
      ),
    },
  },
  {
    name: 'save_practice_progress',
    tag: '练习',
    summary: '保存跨设备练习草稿（0144）',
    description:
      '只写 practice_sessions.draft_answers，不碰 practice_answers 与任何统计口径。只传改过的题，服务端逐题合并；空 Map 表示该题被清空。批量/顺序练习续练靠它；p_mode 同时登记练习方式。',
    params: {
      p_session_id: P('uuid', '练习会话 id', { required: true }),
      p_mode: P('string', '练习方式：instant / batch / sequential', { enum: ['instant', 'batch', 'sequential'], nullable: true }),
      p_answers: P(
        {
          type: 'object',
          additionalProperties: {
            type: 'object',
            properties: {
              answer: { type: 'object', additionalProperties: true },
              is_correct: { type: 'boolean', nullable: true },
              self_mastered: { type: 'boolean', nullable: true },
            },
            additionalProperties: true,
          },
        },
        'question_id → {answer, is_correct, self_mastered}；空对象表示删除该题草稿',
        { required: true, ex: { [EXAMPLE_UUID]: { answer: { type: 'choice', keys: ['A'] }, is_correct: true, self_mastered: null } } },
      ),
    },
  },
  {
    name: 'practice_session_reasons',
    tag: '练习',
    summary: '逐题「为什么推这道题」的依据（0137）',
    description: '解释性数据；失败时客户端静默返回空表，不挡练习主流程。',
    params: {
      p_session_id: P('uuid', '练习会话 id', { required: true }),
    },
  },
  {
    name: 'finish_practice_session',
    tag: '练习',
    summary: '交卷结算（幂等）',
    description:
      '会话已交过卷时返回上一次结算、不报错。返回的 accuracy 分母是总题数（含未作答），与看板「已答数」口径不同。p_duration_ms 传 null 时由服务端按 started_at 推算。',
    params: {
      p_session_id: P('uuid', '练习会话 id', { required: true }),
      p_duration_ms: P('int', '整卷用时（毫秒）；null = 服务端推算', { nullable: true }),
    },
  },
  {
    name: 'abandon_practice_session',
    tag: '练习',
    summary: '放弃练习会话（幂等）',
    description: '把 active 置为 abandoned；**已作答的记录仍留在库里，会计进统计**。会话不是 active 时什么都不做、不报错。',
    params: {
      p_session_id: P('uuid', '练习会话 id', { required: true }),
    },
  },

  // ------------------------------ 考试 ------------------------------
  {
    name: 'list_papers',
    tag: '考试',
    summary: '正式试卷库列表',
    description:
      '只返回已入库、在线、当前版本的正式卷。p_node 传专业节点时含整棵子树；p_kw 是大小写不敏感的包含匹配（服务端用 strpos，不是 LIKE）。**不要给这个函数加 p_kind 参数**——新旧签名并存会让 PostgREST 报 PGRST203；试考卷走 list_trial_papers。',
    params: {
      p_node: P('uuid', '科目/专业节点 id（含子树）', { nullable: true }),
      p_kw: P('string', '卷名关键词', { nullable: true }),
      p_limit: P('int', '分页大小', { required: true, ex: 20 }),
      p_offset: P('int', '偏移量', { required: true, ex: 0 }),
    },
  },
  {
    name: 'list_trial_papers',
    tag: '考试',
    summary: '试考卷库列表（0163）',
    description: '教师自己发布、不走两级审核的小卷，发布后全市学生可见。参数与返回结构与 list_papers 一致（独立函数，避免 PostgREST 重载歧义）。',
    params: {
      p_node: P('uuid', '科目/专业节点 id（含子树）', { nullable: true }),
      p_kw: P('string', '卷名关键词', { nullable: true }),
      p_limit: P('int', '分页大小', { required: true, ex: 20 }),
      p_offset: P('int', '偏移量', { required: true, ex: 0 }),
    },
  },
  {
    name: 'list_my_exam_attempts',
    tag: '考试',
    summary: '我的考试记录（含进行中那一场）',
    description: '进行中的场次是「继续答题」的入口。不直查 exam_attempts：卷名在 paper_versions 上，而那张表的 RLS 只放行仍是当前入库版的版本。',
    params: {
      p_limit: P('int', '分页大小', { required: true, ex: 20 }),
      p_offset: P('int', '偏移量', { required: true, ex: 0 }),
    },
  },
  {
    name: 'start_exam_attempt',
    tag: '考试',
    summary: '开考 / 续考',
    description: '同一份卷同时只能有一场进行中：已有未交卷的那场时，服务端把那一场原样还回来（连同已作答记录），所以开考与续考是同一条路径。读路径会顺手恢复暂停的倒计时。',
    params: {
      p_paper_version_id: P('uuid', '试卷版本 id（paper_versions.id）', { required: true }),
    },
  },
  {
    name: 'get_my_exam_attempt',
    tag: '考试',
    summary: '取回一场考试（续考或看成绩）',
    description: '卷面带不带答案取决于状态：出分后（graded）服务端换成完整快照，考试中与待阅卷期间剥掉答案。读这个接口会恢复暂停的倒计时（0144），所以它是 volatile 的。',
    params: {
      p_attempt_id: P('uuid', '考试场次 id', { required: true }),
    },
  },
  {
    name: 'submit_exam_attempt',
    tag: '考试',
    summary: '交卷（整卷一次提交，服务端判分）',
    description:
      'p_answers 的键必须是 paper_items.id（卷内题项），不是 question_id；没作答的题不要放进来（缺项按空作答处理）。客观题当场给分，主观题置 pending 等教师阅卷。',
    params: {
      p_attempt_id: P('uuid', '考试场次 id', { required: true }),
      p_answers: P(
        { type: 'array', items: { $ref: '#/components/schemas/ExamAnswerItem' } },
        '卷内题项作答列表',
        {
          required: true,
          ex: [{ paper_item_id: EXAMPLE_UUID, answer: { type: 'choice', keys: ['A'] } }],
        },
      ),
      p_duration_ms: P('int', '整卷用时（毫秒）；null = 服务端推算', { nullable: true }),
    },
  },
  {
    name: 'get_exam_drafts',
    tag: '考试',
    summary: '取回未交卷的考试草稿（0144）',
    description: '换台设备继续答靠它；已交卷/已作废的场次服务端一律返回空草稿。返回 draft_answers 与 draft_updated_at。',
    params: {
      p_attempt_id: P('uuid', '考试场次 id', { required: true }),
    },
  },
  {
    name: 'save_exam_answers',
    tag: '考试',
    summary: '保存考试作答草稿（逐题合并）',
    description:
      '只传改过的题，服务端逐题合并——整卷覆盖会让两台设备互相盖掉对方刚写的答案。p_answers 是 paper_item_id → 作答 JSON 的 Map；空 Map 表示清空该题。',
    params: {
      p_attempt_id: P('uuid', '考试场次 id', { required: true }),
      p_answers: P(
        {
          type: 'object',
          additionalProperties: { $ref: '#/components/schemas/SubmittedAnswer' },
        },
        'paper_item_id → 作答 JSON',
        {
          required: true,
          ex: { [EXAMPLE_UUID]: { type: 'text', text: '草稿答案' } },
        },
      ),
    },
  },
  {
    name: 'pause_exam_attempt',
    tag: '考试',
    summary: '暂停考试倒计时（离开考试页时调用，幂等）',
    description: '把剩余毫秒冻结在服务端；恢复发生在读考试的路径上（get_my_exam_attempt / start_exam_attempt），客户端不需要再发 resume。',
    params: {
      p_attempt_id: P('uuid', '考试场次 id', { required: true }),
    },
  },

  // ------------------------------ 首页与统计 ------------------------------
  {
    name: 'practice_dashboard',
    tag: '首页与统计',
    summary: '首页看板聚合',
    params: {
      // 无参数
    },
    description: '返回计数、近 14 天趋势（daily 已补零并按日期升序）、题型分布、错题/收藏数、streak、active_session 与最近作答。active_session 非空表示有进行中的练习；开始新练习会把它静默作废。',
  },
  {
    name: 'platform_stats',
    tag: '首页与统计',
    summary: '平台规模统计',
    description: '学校 / 学生 / 教师 / 市区数量，全局口径，所有登录用户可读；客户端缓存 5 分钟。',
    params: {},
  },
  {
    name: 'my_node_accuracy',
    tag: '成绩榜与试卷分析',
    summary: '本人最近 N 天的知识点正确率',
    description: '返回课程层原始粒度（node_id + 计数），上卷到顶层由客户端按科目树做。',
    params: {
      p_days: P('int', '统计窗口天数', { required: true, ex: 30 }),
    },
  },
  {
    name: 'paper_leaderboard',
    tag: '成绩榜与试卷分析',
    summary: '一份试卷的成绩榜',
    description:
      'p_scope 白名单与 SQL 的 resolve_paper_scope 一字不差：class / school / city / province。服务端按调用者身份夹住可见范围；教师看班级榜没给 p_class_id 时会报 22023「查看班级榜需要先选择班级」。',
    params: {
      p_paper_id: P('uuid', '试卷 id', { required: true }),
      p_scope: P('string', '榜单范围', { enum: ['class', 'school', 'city', 'province'], required: true, ex: 'class' }),
      p_class_id: P('uuid', '班级 id；仅「全班」档且教师查看时需要', { nullable: true }),
    },
  },
  {
    name: 'paper_question_stats',
    tag: '成绩榜与试卷分析',
    summary: '一份试卷的逐题分析',
    description:
      '每题正确率、选项分布、错答名单。门禁比榜单严一档：学生必须自己已经出分，否则服务端抛 42501（选项分布 + 标准答案合起来就是答案本身）。',
    params: {
      p_paper_id: P('uuid', '试卷 id', { required: true }),
      p_scope: P('string', '统计范围', { enum: ['class', 'school', 'city', 'province'], required: true, ex: 'class' }),
      p_class_id: P('uuid', '班级 id；仅「全班」档且教师查看时需要', { nullable: true }),
    },
  },

  // ------------------------------ 学习画像 ------------------------------
  {
    name: 'my_bkt_profile',
    tag: '学习画像',
    summary: '我的 BKT 掌握度画像',
    description: '纯只读的 BKT 计算（单次约 0.4~2s）；客户端按 8 分钟 TTL 缓存。',
    params: {
      p_days: P('int', '统计窗口天数', { required: true, ex: 365 }),
      p_max_items: P('int', '参与计算的最大作答数', { required: true, ex: 600 }),
    },
  },
  {
    name: 'my_bkt_insight',
    tag: '学习画像',
    summary: '按科目子树 / 知识点看 BKT 洞察（0152）',
    description: '题目总数是子树口径（0075：题目可挂任意层级）。移动端固定 p_include_mastery_trend=false（趋势线只在网页端画）。',
    params: {
      p_node_id: P('uuid', '科目/专业/课程节点 id', { nullable: true }),
      p_tag_id: P('uuid', '知识点标签 id', { nullable: true }),
      p_days: P('int', '统计窗口天数', { required: true, ex: 365 }),
      p_include_mastery_trend: P('bool', '是否返回逐周掌握度趋势；移动端传 false', { required: true, ex: false }),
    },
  },
  {
    name: 'student_learning_profile',
    tag: '学习画像',
    summary: '我的六轴学习画像（0128）',
    description: '只回六轴与计数，persona/summary 在客户端拼装。p_student_id 传 null 表示自己。',
    params: {
      p_student_id: P('uuid', '学生 uid；null = 自己', { nullable: true }),
      p_days: P('int', '统计窗口天数', { required: true, ex: 90 }),
    },
  },
  {
    name: 'classmate_learning_profile',
    tag: '学习画像',
    summary: '同班同学的六轴学习画像（0154）',
    description: '权限在服务端：只能读同一个班（class_id 相同且非空）的人。返回体与 student_learning_profile 完全一致。',
    params: {
      p_student_id: P('uuid', '同学 uid', { required: true }),
      p_days: P('int', '统计窗口天数', { required: true, ex: 90 }),
    },
  },
  {
    name: 'my_recommended_practice',
    tag: '学习画像',
    summary: 'AI 推荐练习（只读，返回题目 id）',
    description: '返回推荐题目 id 列表；真正开练仍走 start_practice_session 并传 p_question_ids。',
    params: {
      p_limit: P('int', '推荐题量', { required: true, ex: 20 }),
      p_node_id: P('uuid', '限定科目节点', { nullable: true }),
      p_mode: P('string', '推荐模式', { enum: ['balanced', 'weak', 'review', 'challenge'], required: true, ex: 'balanced' }),
    },
  },

  // ------------------------------ 错题 / 收藏 / 题库 ------------------------------
  {
    name: 'list_my_wrong_questions_v2',
    tag: '错题与收藏',
    summary: '我的错题本（分页/排序/搜索）',
    description: '题目下线/删除后仍返回 available=false 的占位行，界面显示「题目已不可用」；p_sort 只能是服务端白名单值。',
    params: {
      p_limit: P('int', '分页大小', { required: true, ex: 20 }),
      p_offset: P('int', '偏移量', { required: true, ex: 0 }),
      p_sort: P('string', '排序', { enum: ['recent_desc', 'recent_asc', 'wrong_desc', 'wrong_asc'], required: true, ex: 'recent_desc' }),
      p_keyword: P('string', '题干关键词（服务端已转义 % _ \\）', { nullable: true }),
    },
  },
  {
    name: 'my_wrong_question_detail',
    tag: '错题与收藏',
    summary: '错题详情（含当时那份错答）',
    description: '题目已下线时服务端退回当前版本或返回 found=false。',
    params: {
      p_question_id: P('uuid', '题目 id', { required: true }),
    },
  },
  {
    name: 'list_my_favorites',
    tag: '错题与收藏',
    summary: '我的收藏列表（按收藏时间倒序）',
    description: '与错题本同语义：题目不可用时返回占位行，仍可取消收藏。',
    params: {
      p_limit: P('int', '分页大小', { required: true, ex: 20 }),
      p_offset: P('int', '偏移量', { required: true, ex: 0 }),
    },
  },
  {
    name: 'question_accuracy',
    tag: '错题与收藏',
    summary: '批量查询全站正确率',
    description: '单次最多 200 个 id；结果里没有某道题 = 全站还没人自动判分答过它（界面留空，不是 0%）。',
    params: {
      p_question_ids: P('uuid[]', '题目 id 列表（≤200）', { required: true, ex: [EXAMPLE_UUID] }),
    },
  },
  {
    name: 'toggle_favorite',
    tag: '错题与收藏',
    summary: '切换收藏（不是置位）',
    description: '返回切换后的状态（true=已收藏）。语义是 toggle，界面不要拿它做失败重试，否则用户会看到状态莫名跳回。只有已入库且在线的题能收藏。',
    params: {
      p_question_id: P('uuid', '题目 id', { required: true }),
    },
    response: { kind: 'bool', desc: '切换后的收藏状态' },
  },
  {
    name: 'bank_reviewers',
    tag: '题库与题目',
    summary: '题目版本的审核署名',
    description: 'SECURITY DEFINER 的窄口读取：返回版本对应的审核阶段与 decided_by，供题库列表/详情显示「作者 / 审核人」。',
    params: {
      p_version_ids: P('uuid[]', '题目版本 id 列表', { required: true, ex: [EXAMPLE_UUID] }),
    },
    response: { kind: 'array', desc: '每个版本的审核阶段与审核人' },
  },

  // ------------------------------ 评论 ------------------------------
  {
    name: 'count_question_comments',
    tag: '评论',
    summary: '题目评论数（角标）',
    params: {
      p_question_id: P('uuid', '题目 id', { required: true }),
    },
    response: { kind: 'int', desc: '评论总数' },
  },
  {
    name: 'list_question_comments',
    tag: '评论',
    summary: '题目评论列表',
    description: '返回作者姓名/头像、点赞数、我是否已赞，以及 total_count。',
    params: {
      p_question_id: P('uuid', '题目 id', { required: true }),
      p_limit: P('int', '最多返回条数', { required: true, ex: 20 }),
    },
  },
  {
    name: 'create_question_comment',
    tag: '评论',
    summary: '发表评论',
    params: {
      p_question_id: P('uuid', '题目 id', { required: true }),
      p_body: P('string', '评论正文', { required: true, ex: '这道题的解析很清楚' }),
    },
    response: { kind: 'string', desc: '新评论 id' },
  },
  {
    name: 'delete_question_comment',
    tag: '评论',
    summary: '删除自己的评论',
    params: {
      p_comment_id: P('uuid', '评论 id', { required: true }),
    },
    response: { kind: 'void', desc: '删除成功（无返回体）' },
  },
  {
    name: 'toggle_question_comment_like',
    tag: '评论',
    summary: '点赞 / 取消点赞（切换）',
    params: {
      p_comment_id: P('uuid', '评论 id', { required: true }),
    },
    response: { kind: 'int', desc: '切换后的点赞数' },
  },

  // ------------------------------ 题目纠错 ------------------------------
  {
    name: 'submit_question_report',
    tag: '题目纠错',
    summary: '提交题目纠错（学生 → 本题作者）',
    description: '同一道题已有未处理反馈时会被部分唯一索引拒绝（「你已经反馈过这道题了，作者还在处理中」）。',
    params: {
      p_question_id: P('uuid', '题目 id', { required: true }),
      p_version_id: P('uuid', '题目版本 id；纠错记在具体版本上，不会跟着改版漂移', { required: true }),
      p_category: P('string', '问题类型', { enum: ['stem', 'answer', 'explanation', 'other'], required: true, ex: 'answer' }),
      p_content: P('string', '问题描述（2~500 字）', { required: true, ex: '答案与解析不一致' }),
    },
    response: { kind: 'string', desc: '新反馈 id' },
  },
  {
    name: 'list_question_report_messages',
    tag: '题目纠错',
    summary: '一条纠错反馈的往来消息',
    description: '提交人 / 本题作者 / 本题审题人都能读（0084 多方对话）。',
    params: {
      p_report_id: P('uuid', '反馈 id', { required: true }),
    },
    response: { kind: 'array', desc: '消息列表' },
  },
  {
    name: 'post_question_report_message',
    tag: '题目纠错',
    summary: '在纠错反馈下发言',
    description: '结案后服务端会拒绝（「无权在这条反馈下发言（或它已结案）」）。',
    params: {
      p_report_id: P('uuid', '反馈 id', { required: true }),
      p_body: P('string', '消息正文', { required: true, ex: '已确认，下一版修正' }),
    },
  },
  {
    name: 'withdraw_question_report',
    tag: '题目纠错',
    summary: '撤回自己提的纠错反馈（0084）',
    params: {
      p_report_id: P('uuid', '反馈 id', { required: true }),
    },
    response: { kind: 'void', desc: '撤回成功（无返回体）' },
  },

  // ------------------------------ 打卡 ------------------------------
  {
    name: 'my_checkin_calendar',
    tag: '打卡与目标',
    summary: '某个月的打卡月历（0150）',
    description: '月份按北京时间的自然月请求，服务端归一到月初。',
    params: {
      p_month: P('string', '月份，格式 YYYY-MM-01（北京时间）', { required: true, ex: '2026-12-01' }),
    },
  },
  {
    name: 'record_daily_checkin',
    tag: '打卡与目标',
    summary: '记录今日打卡（幂等）',
    description: '返回连续天数 / 累计天数 / 今日目标。只在「刚交卷」的结算弹窗里调用；服务端不校验当天是否真的作答。',
    params: {},
  },
  {
    name: 'set_my_daily_goal',
    tag: '打卡与目标',
    summary: '设置今日目标题数',
    description: '服务端校验 5~200，返回落库后的值。',
    params: {
      p_goal: P('int', '目标题数（5~200）', { required: true, ex: 20 }),
    },
    response: { kind: 'int', desc: '落库后的目标值' },
  },

  // ------------------------------ 复习资料 ------------------------------
  {
    name: 'increment_material_download',
    tag: '复习资料',
    summary: '资料下载计数 +1',
    description: '只在真的「保存到本地」时调用；打开查看不计数。失败时客户端静默（返回 0），不影响下载。',
    params: {
      p_id: P('uuid', '资料 id', { required: true }),
    },
    response: { kind: 'int', desc: '计数结果（失败时 0）' },
  },

  // ------------------------------ 意见反馈 ------------------------------
  {
    name: 'submit_feedback',
    tag: '意见反馈',
    summary: '提交意见反馈（给系统管理员）',
    params: {
      p_category: P('string', '反馈类型', { enum: ['bug', 'feature', 'usage', 'other'], required: true, ex: 'bug' }),
      p_content: P('string', '反馈正文', { required: true, ex: '练习页偶现闪退' }),
      p_contact: P('string', '联系方式（可选）', { nullable: true }),
      p_platform: P('string', '平台', { enum: ['android', 'windows', 'ios', 'web', 'other'], required: true, ex: 'android' }),
      p_client_version: P('string', '客户端版本（可选，如 v3.0.13）', { nullable: true }),
    },
    response: { kind: 'string', desc: '反馈 uuid（客户端取前 8 位展示）' },
  },

  // ------------------------------ 个人资料与身份 ------------------------------
  {
    name: 'update_own_profile',
    tag: '个人资料与身份',
    summary: '改姓名 / 换校 / 换头像（全量覆盖）',
    description: 'p_avatar_url 默认 null 且写库走 nullif(trim())：**只改名不传头像会清空头像**，调用方必须始终带上当前头像。学校必须存在且启用；有生效的教研组长任命时禁止换校。',
    params: {
      p_name: P('string', '姓名', { required: true, ex: '张三' }),
      p_school_id: P('uuid', '学校 id；null = 解绑学校', { nullable: true }),
      p_avatar_url: P('string', '当前头像的 OSS key；null = 清除头像', { nullable: true }),
    },
  },
  {
    name: 'update_my_enrollment',
    tag: '个人资料与身份',
    summary: '维护就读信息（旧版全量覆盖）',
    description: '没传的字段会被清空（服务端对每个字段做 nullif(trim(coalesce(...,\'\')))）。入学年份 2000~2100；专业大类/专业 ≤40 字，班级 ≤20 字。保留给未升级客户端，新流程用 update_my_study_info。',
    params: {
      p_enroll_year: P('int', '入学年份（2000~2100）', { nullable: true }),
      p_major_category: P('string', '专业大类（≤40 字）', { nullable: true }),
      p_major: P('string', '专业（≤40 字）', { nullable: true }),
      p_class_name: P('string', '班级名（≤20 字）', { nullable: true }),
    },
  },
  {
    name: 'update_my_study_info',
    tag: '个人资料与身份',
    summary: '入学年份 + 班级（0063）',
    description: 'p_class_id 传 null = **主动清班**（不是「不改」）。服务端要求本人已绑定学校，否则连只改入学年份都会被拒。',
    params: {
      p_enroll_year: P('int', '入学年份', { nullable: true }),
      p_class_id: P('uuid', '班级 id；null = 清班', { nullable: true }),
    },
  },
  {
    name: 'update_own_profile_background',
    tag: '个人资料与身份',
    summary: '设置 / 清除「我的」页背景图（0156）',
    description: 'p_background_url 是 OSS 相对 key（backgrounds/…）；null = 恢复默认封面。',
    params: {
      p_background_url: P('string', '背景图 OSS key；null = 默认', { nullable: true }),
    },
  },
  {
    name: 'request_teacher_identity',
    tag: '个人资料与身份',
    summary: '申请教师身份（学生 → teacher_pending）',
    description: '服务端要求已绑定学校；已是教师或已在审核中会直接报错。成功后要重新拉档案。',
    params: {},
  },
  {
    name: 'is_teacher',
    tag: '个人资料与身份',
    summary: '服务端教师权限校验',
    description: '与数据库 is_teacher() 同义：identity=teacher 或 is_admin。适合敏感操作前校验；界面分支用本地档案即可。',
    params: {},
    response: { kind: 'bool', desc: '是否具备教师权限' },
  },

  // ------------------------------ 账号安全 ------------------------------
  {
    name: 'self_reset_password',
    tag: '账号安全',
    summary: '未登录自助重置密码（全库唯一对 anon 开放的业务函数）',
    description:
      '用手机号/邮箱 + 姓名 + 新密码自助改密（0072-0074）。服务端**不 raise** 而是返回 {ok, error}（HTTP 200），否则失败计数会随事务回滚、限流失效。ok=true 后客户端会立刻用新密码重新登录。',
    params: {
      p_identifier: P('string', '手机号或邮箱', { required: true, ex: '13800138000' }),
      p_name: P('string', '姓名（用于核验）', { required: true, ex: '张三' }),
      p_new_password: P('string', '新密码', { required: true, ex: 'NewPass1234' }),
    },
    security: [{ supabaseApikey: [] }],
    response: {
      kind: 'object',
      desc: '服务端始终 200；ok=true 表示改密成功，ok=false 时 error 是中文文案',
    },
  },

  // ------------------------------ 登录设备 ------------------------------
  {
    name: 'register_user_device',
    tag: '登录设备',
    summary: '注册当前会话设备 / 心跳（0159）',
    description:
      '返回 false = 当前会话已被其他设备删除，客户端应本地登出。约定每 60 秒调一次（前台）。服务端未执行 0159 时客户端按 true 静默跳过。',
    params: {
      p_device_name: P('string', '设备名（Android 厂商+型号 / Windows 计算机名）', { required: true, ex: 'Xiaomi 14' }),
      p_platform: P('string', '平台描述', { required: true, ex: 'Android 14' }),
      p_app_version: P('string', '客户端版本（version+buildNumber）', { required: true, ex: '3.0.13+130' }),
    },
    response: { kind: 'bool', desc: 'true=当前会话仍有效；false=已被踢下线' },
  },
  {
    name: 'list_my_devices',
    tag: '登录设备',
    summary: '我的登录设备 / 会话列表',
    description: '合并 user_devices 与 auth.sessions；服务端未升级时客户端显示「暂不可用」而不是空列表。',
    params: {},
    response: { kind: 'array', desc: '设备/会话行' },
  },
  {
    name: 'revoke_user_device',
    tag: '登录设备',
    summary: '下线一个登录设备会话',
    params: {
      p_session_id: P('uuid', 'GoTrue 会话 id', { required: true }),
    },
    response: { kind: 'bool', desc: '是否成功' },
  },
]

// ---------------------------------------------------------------------------
// PostgREST 只读表查询（11 张，全部 GET）
// ---------------------------------------------------------------------------

const TABLES = [
  {
    table: 'profiles',
    summary: '读取用户档案（本人 / 同学名册 / 批量署名）',
    description: [
      '客户端三种用法：',
      '· 本人档案：user_id=eq.<我的 uid> + Accept: application/vnd.pgrst.object+json（maybeSingle）；',
      '· 同班同学名册：class_id=eq.<班级 id>&identity=eq.student&order=name.asc；',
      '· 批量署名：user_id=in.(<uid>,<uid>)（题库作者/审核人）。',
      'RLS 为 select_any_auth：登录用户可读。写档案走 update_own_profile 等 RPC，这里只读。',
    ].join('\n'),
    acceptSingle: true,
    params: {
      select: P('string', '返回列（逗号分隔）。Profile 模型依赖这些列，新增字段要同步加进 select', {
        required: true,
        ex: 'user_id,name,email,phone,school_id,is_admin,avatar_url,background_url,identity,enroll_year,major_category,major,class_name,class_id,major_node_id',
      }),
      user_id: P('string', 'PostgREST 过滤：eq.<uuid> 或 in.(<uuid>,<uuid>)', { ex: `eq.${EXAMPLE_UUID}` }),
      class_id: P('string', '同班名册：eq.<班级 uuid>', { ex: `eq.${EXAMPLE_UUID}` }),
      identity: P('string', 'eq.student（只取学生）', { ex: 'eq.student' }),
      order: P('string', '排序，如 name.asc', { ex: 'name.asc' }),
    },
  },
  {
    table: 'classes',
    summary: '班级列表（注册 / 改就读信息的选择器）',
    description: '先选学校再选班级。**刻意不过滤 is_active**：停用的班不能再被选进去，但已在停用班里的学生仍要看见自己那个班。',
    params: {
      select: P('string', '返回列', { required: true, ex: 'id,school_id,major_node_id,name,is_active' }),
      school_id: P('string', 'eq.<学校 uuid>', { ex: `eq.${EXAMPLE_UUID}` }),
      order: P('string', '排序', { ex: 'name.asc' }),
    },
  },
  {
    table: 'schools',
    summary: '学校列表',
    description: '注册与档案改校的选择器；已登录与未登录（anon）都可读。客户端缓存 10 分钟。',
    params: {
      select: P('string', '返回列', { required: true, ex: 'id,name,is_active' }),
      is_active: P('string', 'eq.true 只看启用中的学校', { ex: 'eq.true' }),
      order: P('string', '排序', { ex: 'name.asc' }),
    },
  },
  {
    table: 'subject_nodes',
    summary: '科目树（公共学科 / 专业大类 / 专业 / 课程四层）',
    description: '扁平返回，parent_id 自引用，由客户端组装成树。题目可挂任意层级（0075），筛选值只有一个 nodeId。',
    params: {
      select: P('string', '返回列', { required: true, ex: 'id,parent_id,scope,kind,name,sort_order,is_frozen' }),
      order: P('string', '排序', { ex: 'sort_order.asc,name.asc' }),
    },
  },
  {
    table: 'tags',
    summary: '知识点标签词表',
    description: '标签是树（parent_id），可挂在任意科目节点下（0096）。客户端按当前科目收口。',
    params: {
      select: P('string', '返回列', { required: true, ex: 'id,name,parent_id,subject_node_id,sort_order' }),
      order: P('string', '排序', { ex: 'sort_order.asc,name.asc' }),
    },
  },
  {
    table: 'questions',
    summary: '题目详情（当前已发布版本）',
    description: [
      '反向嵌入的外键 hint 必须是 `!fk_questions_current_version`（走 questions.current_published_version_id → question_versions.id），与列表查询的正向 hint 不是同一个，写错会 300。',
      '`!inner` 与显式 version.status=published 都不能省：前者让内嵌过滤能剔除主行，后者抵消 RLS 对作者本人旧版本的放行。',
      '配合 Accept: application/vnd.pgrst.object+json 取单行（maybeSingle）。',
    ].join('\n'),
    acceptSingle: true,
    params: {
      select: P('string', '返回列 + 嵌入（含外键 hint）', {
        required: true,
        ex: 'id,school_id,course_node_id,state,school:schools(name),version:question_versions!fk_questions_current_version!inner(id,version_no,qtype,difficulty,content,published_at,status,created_by,version_tags(tag_name))',
      }),
      id: P('string', 'eq.<题目 uuid>', { ex: `eq.${EXAMPLE_UUID}` }),
      state: P('string', 'eq.live（题目在线）', { ex: 'eq.live' }),
      'version.status': P('string', 'eq.published（当前版本已入库）', { ex: 'eq.published' }),
    },
  },
  {
    table: 'question_versions',
    summary: '题库列表（已入库题目分页查询）',
    description: [
      '列表查询必须带外键 hint `questions!question_versions_question_id_fkey`：questions ↔ question_versions 是双外键，不带会让 PostgREST 返回 300。',
      '版本上嵌 `version_tags(tag_name)` 与 `question:questions!...!inner(...)`；!inner 让 question.state / course_node_id 等内嵌过滤能剔除主行。',
      '带 Prefer: count=exact 时响应头 Content-Range 给出总数（分页需要）。',
    ].join('\n'),
    preferCount: true,
    params: {
      select: P('string', '返回列 + 嵌入（含外键 hint）', {
        required: true,
        ex: 'id,question_id,version_no,qtype,difficulty,content,published_at,version_tags(tag_name),question:questions!question_versions_question_id_fkey!inner(id,school_id,course_node_id,state,school:schools(name))',
      }),
      status: P('string', 'eq.published', { ex: 'eq.published' }),
      'question.state': P('string', 'eq.live', { ex: 'eq.live' }),
      qtype: P('string', 'in.(single_choice,multiple_choice,…)', { ex: 'in.(single_choice,multiple_choice)' }),
      difficulty: P('string', 'in.(1,2,3)', { ex: 'in.(1,2,3)' }),
      search_text: P('string', 'ilike.*关键词*（题干全文检索）', { ex: 'ilike.*网络*' }),
      'question.course_node_id': P('string', 'in.(<节点 uuid>,…)（子树已在客户端展开）', { ex: `in.(${EXAMPLE_UUID})` }),
      id: P('string', 'in.(<版本 uuid>,…)（按标签命中的版本 id 过滤）', { ex: `in.(${EXAMPLE_UUID})` }),
      order: P('string', '排序', { ex: 'published_at.desc' }),
      limit: P('int', '分页大小', { ex: 10 }),
      offset: P('int', '偏移量', { ex: 0 }),
    },
  },
  {
    table: 'version_tags',
    summary: '题目版本 ↔ 知识点标签',
    description: '标签是多对多，PostgREST 无法在过滤层直接 join：客户端先在这里取命中的 version_id，再拿 id=in.(...) 去筛 question_versions。',
    params: {
      select: P('string', '返回列（只需 version_id）', { required: true, ex: 'version_id' }),
      tag_id: P('string', 'eq.<标签 uuid>', { ex: `eq.${EXAMPLE_UUID}` }),
    },
  },
  {
    table: 'review_materials',
    summary: '复习资料列表（搜索 / 筛选 / 分页）',
    description: [
      '`schools(name)` 可以直接嵌（review_materials.school_id 有外键）；creator_id 指向 auth.users，与 profiles 没有外键，只能另查一次。',
      'RLS 自动限定可见范围（全市共享，未发布的只有作者与管理员看得到），不要手工加可见性过滤。',
      '带 Prefer: count=exact 时响应头 Content-Range 给出总数。',
    ].join('\n'),
    preferCount: true,
    params: {
      select: P('string', '返回列 + 嵌入', {
        required: true,
        ex: 'id,object_key,bucket,size,mime,title,description,kind,course_node_id,creator_id,school_id,download_count,created_at,schools(name)',
      }),
      course_node_id: P('string', 'in.(<节点 uuid>,…)，子树已在客户端展开', { ex: `in.(${EXAMPLE_UUID})` }),
      kind: P('string', 'in.(pdf,word,sheet,slide,image,audio,video,other)', { ex: 'in.(pdf,image)' }),
      search_text: P('string', 'ilike.*关键词*（标题+简介生成列，已 lower）', { ex: 'ilike.*网络*' }),
      order: P('string', '排序', { ex: 'created_at.desc' }),
      limit: P('int', '分页大小', { ex: 20 }),
      offset: P('int', '偏移量', { ex: 0 }),
    },
  },
  {
    table: 'practice_sessions',
    summary: '练习记录列表',
    description: 'RLS 自动限定为本人行；按 started_at 倒序分页。scored=false 表示课堂讲练（不计分）。',
    params: {
      select: P('string', '返回列', {
        required: true,
        ex: 'id,source,status,started_at,submitted_at,duration_ms,total_count,answered_count,correct_count,scored',
      }),
      order: P('string', '排序', { ex: 'started_at.desc' }),
      limit: P('int', '分页大小', { ex: 20 }),
      offset: P('int', '偏移量', { ex: 0 }),
    },
  },
  {
    table: 'question_reports',
    summary: '我在某道题上提过的最近一条纠错反馈',
    description: '**必须显式按 reporter_id 过滤**：0084 起 RLS 也放行别人的行（让审题人看见教师申诉），不加这一条会把别人的反馈当成「我的」。配合 Accept: application/vnd.pgrst.object+json 取单行。',
    acceptSingle: true,
    params: {
      select: P('string', '返回列', { required: true, ex: 'id,status,category,content,resolve_note,resolved_at,created_at' }),
      question_id: P('string', 'eq.<题目 uuid>', { ex: `eq.${EXAMPLE_UUID}` }),
      reporter_id: P('string', 'eq.<我的 uid>（必须显式过滤）', { ex: `eq.${EXAMPLE_UUID}` }),
      order: P('string', '排序', { ex: 'created_at.desc' }),
      limit: P('int', '取最近一条', { ex: 1 }),
    },
  },
]

// ---------------------------------------------------------------------------
// 鉴权（Supabase GoTrue）
// ---------------------------------------------------------------------------

const AUTH_PATHS = {
  '/auth/v1/token': {
    post: {
      tags: ['鉴权'],
      summary: '登录 / 刷新令牌（GoTrue）',
      description: [
        'Flutter 客户端用密码授权登录：手机号先归一成 11 位并合成邮箱 `<手机号>@phone.myquiz.cn`，与邮箱走同一个接口。',
        'grant_type=refresh_token 时用一次性 refresh_token 换新会话；并发刷新只有一个能成，客户端做了单飞。',
        '此接口不需要 Bearer，只需 apikey。',
      ].join('\n'),
      operationId: 'auth_token',
      security: [{ supabaseApikey: [] }],
      parameters: [
        {
          name: 'grant_type',
          in: 'query',
          required: true,
          description: 'password=密码登录；refresh_token=刷新令牌',
          schema: { type: 'string', enum: ['password', 'refresh_token'] },
          example: 'password',
        },
      ],
      requestBody: {
        required: true,
        content: {
          'application/json': {
            schema: {
              type: 'object',
              properties: {
                email: { type: 'string', description: '仅 grant_type=password；手机号账号传合成邮箱' },
                password: { type: 'string', description: '仅 grant_type=password' },
                refresh_token: { type: 'string', description: '仅 grant_type=refresh_token（一次性）' },
              },
            },
            examples: {
              password: {
                summary: '手机号密码登录',
                value: { email: '13800138000@phone.myquiz.cn', password: 'YourPassword123' },
              },
              refresh: { summary: '刷新令牌', value: { refresh_token: 'v1-...' } },
            },
          },
        },
      },
      responses: {
        '200': {
          description: '登录成功，返回会话',
          content: { 'application/json': { schema: { $ref: '#/components/schemas/AuthSession' } } },
        },
        '400': { $ref: '#/components/responses/BadRequest' },
        '401': { $ref: '#/components/responses/Unauthorized' },
      },
    },
  },
  '/auth/v1/signup': {
    post: {
      tags: ['鉴权'],
      summary: '注册（学生 / 教师）',
      description:
        '本项目关闭了邮箱确认，注册通常直接返回 session。用户元数据经数据库触发器 handle_new_user 建 profiles 行。手机号账号同样用合成邮箱。',
      operationId: 'auth_signup',
      security: [{ supabaseApikey: [] }],
      requestBody: {
        required: true,
        content: {
          'application/json': {
            schema: {
              type: 'object',
              required: ['email', 'password'],
              properties: {
                email: { type: 'string', description: '邮箱，或手机号合成地址' },
                password: { type: 'string' },
                data: {
                  type: 'object',
                  description: '用户元数据（写进 profiles）',
                  properties: {
                    name: { type: 'string' },
                    identity: { type: 'string', enum: ['student', 'teacher'] },
                    phone: { type: 'string', description: '手机号（可选）' },
                    school_id: { type: 'string', format: 'uuid' },
                    enroll_year: { type: 'integer' },
                    class_id: { type: 'string', format: 'uuid' },
                  },
                },
              },
            },
            example: {
              email: '13800138000@phone.myquiz.cn',
              password: 'YourPassword123',
              data: { name: '张三', identity: 'student', phone: '13800138000', school_id: EXAMPLE_UUID, enroll_year: 2026, class_id: EXAMPLE_UUID },
            },
          },
        },
      },
      responses: {
        '200': {
          description: '注册成功',
          content: {
            'application/json': {
              schema: {
                type: 'object',
                properties: {
                  access_token: { type: 'string' },
                  refresh_token: { type: 'string' },
                  user: { type: 'object', additionalProperties: true },
                },
              },
            },
          },
        },
        '400': { $ref: '#/components/responses/BadRequest' },
      },
    },
  },
  '/auth/v1/logout': {
    post: {
      tags: ['鉴权'],
      summary: '登出当前会话',
      description: '客户端用默认 scope=local：只结束当前设备的会话，不影响其他登录设备。',
      operationId: 'auth_logout',
      parameters: [
        {
          name: 'scope',
          in: 'query',
          required: false,
          description: '登出范围',
          schema: { type: 'string', enum: ['local', 'global', 'others'], default: 'local' },
          example: 'local',
        },
      ],
      responses: {
        '204': { description: '已登出（无响应体）' },
        '401': { $ref: '#/components/responses/Unauthorized' },
      },
    },
  },
  '/auth/v1/user': {
    put: {
      tags: ['鉴权'],
      summary: '修改当前用户（改密码走这里）',
      description: 'Flutter 端改密码前会先用旧密码 signInWithPassword 校验一次，再 PUT password。',
      operationId: 'auth_update_user',
      requestBody: {
        required: true,
        content: {
          'application/json': {
            schema: {
              type: 'object',
              properties: {
                password: { type: 'string', description: '新密码' },
                email: { type: 'string' },
                data: { type: 'object', additionalProperties: true },
              },
            },
            example: { password: 'NewPassword123' },
          },
        },
      },
      responses: {
        '200': {
          description: '更新成功，返回用户对象',
          content: { 'application/json': { schema: { type: 'object', additionalProperties: true } } },
        },
        '400': { $ref: '#/components/responses/BadRequest' },
        '401': { $ref: '#/components/responses/Unauthorized' },
      },
    },
  },
}

// ---------------------------------------------------------------------------
// 网页端 API 与 OSS
// ---------------------------------------------------------------------------

const API_SERVER = {
  url: '{apiBaseUrl}',
  description: '网页端 API（生产 https://myquiz.cn；开发 http://localhost:3000）',
  variables: {
    apiBaseUrl: { default: 'https://myquiz.cn', description: 'Next.js 站点地址（Env.apiBaseUrl）' },
  },
}

const OSS_SERVER = {
  url: 'https://{ossHost}',
  description: '阿里云 OSS 公网域名（Env.ossPublicHost）',
  variables: {
    ossHost: {
      default: 'mianyang-question-bank.oss-cn-chengdu.aliyuncs.com',
      description: 'OSS 公网 CNAME / 默认域名，不带协议',
    },
  },
}

const UPLOAD_SERVER = {
  url: '{ossUploadUrl}',
  description: 'POST /api/oss/sign 返回的 uploadUrl（桶根地址）；重新取签名后整体替换',
  variables: {
    ossUploadUrl: {
      default: 'https://mianyang-question-bank.oss-cn-chengdu.aliyuncs.com',
      description: '签名接口返回的 uploadUrl',
    },
  },
}

const EXTRA_PATHS = {
  '/api/oss/sign': {
    servers: [API_SERVER],
    post: {
      tags: ['文件上传（OSS）'],
      summary: '获取 OSS 直传签名（Bearer 鉴权）',
      description: [
        'AccessKey/Bucket/Endpoint 只存在于网页端服务端，客户端拿到的是一次性的 policy 与 signature，对象 key 由服务端生成（`{prefix}YYYY/MM/<uuid>.<ext>`）。',
        '用途与上限见网页端 lib/media-spec.js：question_media（图片 20MB/音频 200MB/视频 1GB/文档 200MB）、avatar（≤5MB）、profile_background（≤8MB）。',
        'Flutter 端先请求本接口，再把返回的 fields 原样、按序放进 multipart（file 最后）POST 到 uploadUrl。',
        '4xx/5xx 返回 `{error: "中文文案"}`；客户端在连接失败时会回退到 SHARE_BASE_URL 再试一次。',
      ].join('\n'),
      operationId: 'web_oss_sign',
      security: [{ supabaseBearer: [] }],
      requestBody: {
        required: true,
        content: { 'application/json': { schema: { $ref: '#/components/schemas/OssSignRequest' } } },
      },
      responses: {
        '200': {
          description: '签名成功',
          content: { 'application/json': { schema: { $ref: '#/components/schemas/OssSignResponse' } } },
        },
        '400': {
          description: '未知用途 / 不支持的文件类型 / 文件过大 / 请求体不合法',
          content: { 'application/json': { schema: { $ref: '#/components/schemas/ErrorBody' } } },
        },
        '401': {
          description: '未登录或会话过期',
          content: { 'application/json': { schema: { $ref: '#/components/schemas/ErrorBody' } } },
        },
        '403': {
          description: '只有教师可以上传复习资料（purpose=material）',
          content: { 'application/json': { schema: { $ref: '#/components/schemas/ErrorBody' } } },
        },
        '500': {
          description: '服务端未配置 OSS 环境变量等内部错误',
          content: { 'application/json': { schema: { $ref: '#/components/schemas/ErrorBody' } } },
        },
      },
    },
  },
  '/': {
    servers: [UPLOAD_SERVER],
    post: {
      tags: ['文件上传（OSS）'],
      summary: 'OSS 预签名直传（multipart/form-data）',
      description: [
        '把 POST /api/oss/sign 返回的 fields **全部、按原顺序**作为表单字段，`file` 放在最后一个字段。',
        '顺序错了或 file 不在最后，OSS 会以 400 结束。policy 已固定 key / Content-Type / size range，只允许写这一个对象。',
        '成功标准是 HTTP 200（policy 里已固定 success_action_status=200）。',
      ].join('\n'),
      operationId: 'oss_upload_post',
      security: [],
      requestBody: {
        required: true,
        content: {
          'multipart/form-data': {
            schema: {
              type: 'object',
              required: ['key', 'policy', 'OSSAccessKeyId', 'signature', 'Content-Type', 'file'],
              properties: {
                key: { type: 'string', description: '服务端生成的对象 key（如 avatars/2026/12/xxx.png）' },
                policy: { type: 'string', description: 'Base64 policy' },
                OSSAccessKeyId: { type: 'string', description: 'STS / 子账号 AccessKeyId（服务端下发）' },
                signature: { type: 'string', description: 'HMAC-SHA1 签名' },
                'Content-Type': { type: 'string', description: '必须与签名时的 mime 完全一致' },
                success_action_status: { type: 'string', description: '固定 200' },
                file: { type: 'string', format: 'binary', description: '文件本体，必须放最后' },
              },
            },
          },
        },
      },
      responses: {
        '200': { description: '上传成功（空响应体）' },
        '400': { description: 'policy 校验失败 / 字段顺序错误 / 文件过大' },
      },
    },
  },
  '/client/latest.json': {
    servers: [OSS_SERVER],
    get: {
      tags: ['客户端更新'],
      summary: '客户端版本清单',
      description: '由发布流水线写入 OSS；客户端带时间戳绕 CDN 缓存。Android 资产的 url 指向网页端 /download/apk 落地页，Windows 指向 OSS 直链。',
      operationId: 'oss_update_manifest',
      security: [],
      parameters: [
        {
          name: 't',
          in: 'query',
          required: false,
          description: '缓存戳（毫秒时间戳），绕开 CDN 旧缓存',
          schema: { type: 'integer' },
          example: 1765000000000,
        },
      ],
      responses: {
        '200': {
          description: '版本清单',
          content: { 'application/json': { schema: { $ref: '#/components/schemas/UpdateManifest' } } },
        },
        '404': { description: '清单尚未发布' },
      },
    },
  },
  '/{objectKey}': {
    servers: [OSS_SERVER],
    get: {
      tags: ['文件上传（OSS）'],
      summary: '读取媒体对象（题目图片/音视频/附件、头像、资料）',
      description: '公开只读，无需鉴权。objectKey 形如 `qbank/2026/12/xxx.png`、`avatars/…`、`backgrounds/…`、`materials/…`。图片可带 OSS 图片处理参数。',
      operationId: 'oss_object_get',
      security: [],
      parameters: [
        {
          name: 'objectKey',
          in: 'path',
          required: true,
          description: '对象 key（可包含斜杠）',
          schema: { type: 'string' },
          example: 'qbank/2026/12/00000000-0000-0000-0000-000000000000.png',
        },
        {
          name: 'x-oss-process',
          in: 'query',
          required: false,
          description: 'OSS 图片处理，如缩放/质量/格式',
          schema: { type: 'string' },
          example: 'image/resize,w_800/quality,q_80/format,webp',
        },
      ],
      responses: {
        '200': { description: '对象内容（二进制）' },
        '404': { description: '对象不存在' },
      },
    },
  },
}

// ---------------------------------------------------------------------------
// 组装
// ---------------------------------------------------------------------------

const ROOT_SERVER = {
  url: 'https://{supabaseHost}',
  description: 'Supabase（生产 https://api.myquiz.cn，Cloudflare 反代；开发 https://<project-ref>.supabase.co）',
  variables: {
    supabaseHost: {
      default: 'api.myquiz.cn',
      description: 'Supabase 项目域名（Env.supabaseUrl 去掉协议）',
    },
  },
}

const TAGS = [
  { name: '鉴权', description: 'Supabase GoTrue：密码登录/刷新、注册、登出、改密；手机号经合成邮箱登录' },
  { name: '练习', description: '练习会话：组卷、续练、判题、交卷、草稿' },
  { name: '考试', description: '试卷库、开考/续考、交卷、草稿与暂停' },
  { name: '首页与统计', description: '首页看板与平台规模' },
  { name: '成绩榜与试卷分析', description: '成绩榜、逐题分析、本人知识点正确率' },
  { name: '学习画像', description: 'BKT 掌握度、六轴学习画像、AI 推荐练习' },
  { name: '错题与收藏', description: '错题本、收藏、全站正确率' },
  { name: '题库与题目', description: '题目署名与题库相关 RPC（题目列表/详情见「数据表」）' },
  { name: '评论', description: '题目公开评论与点赞（0155）' },
  { name: '题目纠错', description: '学生 → 作者的题目纠错与对话（0066/0084）' },
  { name: '打卡与目标', description: '每日打卡月历与今日目标' },
  { name: '复习资料', description: '资料列表与下载计数' },
  { name: '意见反馈', description: '提交给系统管理员的意见反馈' },
  { name: '个人资料与身份', description: '档案、就读信息、头像/背景、教师身份' },
  { name: '账号安全', description: '未登录自助重置密码' },
  { name: '登录设备', description: '设备注册/列表/下线（0159）' },
  { name: '数据表（PostgREST）', description: '客户端直接读取的表/视图（只读，RLS 限定范围）' },
  { name: '文件上传（OSS）', description: '阿里云 OSS 预签名直传与公开读取' },
  { name: '客户端更新', description: '版本清单（OSS 静态文件）' },
]

function buildDocument() {
  const paths = {}

  paths['/auth/v1/token'] = AUTH_PATHS['/auth/v1/token']
  paths['/auth/v1/signup'] = AUTH_PATHS['/auth/v1/signup']
  paths['/auth/v1/logout'] = AUTH_PATHS['/auth/v1/logout']
  paths['/auth/v1/user'] = AUTH_PATHS['/auth/v1/user']

  for (const entry of RPC_ENDPOINTS) {
    const op = {
      tags: [entry.tag],
      summary: entry.summary,
      description: entry.description,
      operationId: `rpc_${entry.name}`,
      responses: {
        '200': successResponse(entry),
        '400': { $ref: '#/components/responses/BadRequest' },
        '401': { $ref: '#/components/responses/Unauthorized' },
      },
    }
    if (entry.security) op.security = entry.security
    if (entry.params && Object.keys(entry.params).length) {
      const { schema, example } = buildBody(entry.params)
      op.requestBody = {
        required: true,
        content: { 'application/json': { schema, example } },
      }
    }
    paths[`/rest/v1/rpc/${entry.name}`] = { post: op }
  }

  for (const entry of TABLES) {
    const parameters = Object.entries(entry.params).map(([name, param]) => ({
      name,
      in: 'query',
      required: !!param.required,
      description: param.desc,
      schema: schemaOf(param.kind, param),
      example: exampleOf(param),
    }))
    if (entry.preferCount) {
      parameters.push({
        name: 'Prefer',
        in: 'header',
        required: false,
        description: 'count=exact：让响应头 Content-Range 带上总数',
        schema: { type: 'string' },
        example: 'count=exact',
      })
    }
    if (entry.acceptSingle) {
      parameters.push({
        name: 'Accept',
        in: 'header',
        required: false,
        description: '取单行（maybeSingle）：application/vnd.pgrst.object+json；不传则返回数组',
        schema: { type: 'string' },
        example: 'application/vnd.pgrst.object+json',
      })
    }
    paths[`/rest/v1/${entry.table}`] = {
      get: {
        tags: ['数据表（PostgREST）'],
        summary: entry.summary,
        description: entry.description,
        operationId: `table_${entry.table}`,
        parameters,
        responses: {
          '200': {
            description: entry.acceptSingle
              ? '数组；带 Accept: application/vnd.pgrst.object+json 时为单个对象'
              : '数据行数组；带 Prefer: count=exact 时 Content-Range 含总数',
            content: {
              'application/json': {
                schema: { type: 'array', items: { type: 'object', additionalProperties: true } },
              },
            },
          },
          '400': { $ref: '#/components/responses/BadRequest' },
          '401': { $ref: '#/components/responses/Unauthorized' },
        },
      },
    }
  }

  Object.assign(paths, EXTRA_PATHS)

  return {
    openapi: '3.0.3',
    info: {
      title: '绵阳职教高考题库 · Flutter 客户端 API',
      version: '1.0.0',
      description: [
        '由 `mianyang_quiz/lib/apis/` 源码盘点生成，覆盖 Flutter 客户端调用的全部接口：',
        '· Supabase PostgREST RPC（58 个，业务读写）；',
        '· PostgREST 只读表查询（11 张表/视图）；',
        '· Supabase GoTrue 鉴权（登录/刷新/注册/登出/改密）；',
        '· 网页端 OSS 签名接口与阿里云 OSS 直传/读取、客户端更新清单。',
        '生产基础地址：Supabase `https://api.myquiz.cn`（Cloudflare 反代）、网页端 `https://myquiz.cn`、OSS `mianyang-question-bank.oss-cn-chengdu.aliyuncs.com`。',
        '认证：先调 `POST /auth/v1/token?grant_type=password` 拿 access_token；之后 RPC 与表查询都带 `apikey` + `Authorization: Bearer <access_token>`。',
        '客户端没有 Supabase Storage / Realtime / Edge Functions；媒体一律走阿里云 OSS。',
        '重新生成：`node api/generate-openapi.mjs`；一致性自检：`node api/generate-openapi.mjs --check`。',
      ].join('\n'),
    },
    servers: [ROOT_SERVER],
    security: [{ supabaseApikey: [], supabaseBearer: [] }],
    tags: TAGS,
    components: {
      securitySchemes: {
        supabaseApikey: {
          type: 'apiKey',
          in: 'header',
          name: 'apikey',
          description: 'Supabase 可发布密钥（sb_publishable_…），见客户端 config/dev.json（不入库）',
        },
        supabaseBearer: {
          type: 'http',
          scheme: 'bearer',
          bearerFormat: 'JWT',
          description: '登录返回的 access_token；401 时客户端自动刷新并重放一次',
        },
      },
      schemas: SCHEMAS,
      responses: RESPONSES,
    },
    paths,
  }
}

// ---------------------------------------------------------------------------
// Dart 源码一致性自检
// ---------------------------------------------------------------------------

/** 取第 start 个字符处 `.rpc` 调用的第一个实参表达式。 */
function firstRpcArgument(src, start) {
  // 调用可能写成 `.rpc<Map<String, dynamic>>(`，也可能不带泛型 `.rpc(`；
  // 泛型里不会有圆括号，所以直接找 start 之后的第一个 '(' 就是调用括号。
  const open = src.indexOf('(', start)
  if (open === -1) return ''
  let depth = 0
  let quote = null
  const begin = open + 1
  for (let i = open; i < src.length; i++) {
    const ch = src[i]
    if (quote) {
      if (ch === '\\') i++
      else if (ch === quote) quote = null
      continue
    }
    if (ch === "'" || ch === '"') quote = ch
    else if (ch === '(') depth++
    else if (ch === ')') {
      depth--
      if (depth === 0) return src.slice(begin, i)
    } else if (ch === ',' && depth === 1) {
      return src.slice(begin, i)
    }
  }
  return ''
}

function collectRpcNamesFromDart() {
  const dir = join(CLIENT_ROOT, 'lib', 'apis')
  const names = new Set()
  for (const file of readdirSync(dir)) {
    if (!file.endsWith('.dart')) continue
    const src = readFileSync(join(dir, file), 'utf8')
    let idx = 0
    while (true) {
      const start = src.indexOf('.rpc', idx)
      if (start === -1) break
      const arg = firstRpcArgument(src, start)
      for (const match of arg.matchAll(/'([a-z][a-z0-9_]+)'/g)) {
        const name = match[1]
        if (name.includes('_') && !name.startsWith('p_')) names.add(name)
      }
      idx = start + 4
    }
  }
  return names
}

function checkAgainstDart() {
  const declaredList = RPC_ENDPOINTS.map((entry) => entry.name)
  const duplicates = declaredList.filter((name, index) => declaredList.indexOf(name) !== index)
  if (duplicates.length) {
    console.error('清单内有重复 RPC：', [...new Set(duplicates)].join(', '))
    return false
  }
  const declared = new Set(declaredList)
  const found = collectRpcNamesFromDart()
  const missing = [...found].filter((name) => !declared.has(name)).sort()
  const extra = [...declared].filter((name) => !found.has(name)).sort()
  if (missing.length || extra.length) {
    console.error('RPC 清单与 lib/apis/*.dart 不一致：')
    if (missing.length) console.error('  源码里有、清单里没有：', missing.join(', '))
    if (extra.length) console.error('  清单里有、源码里没找到：', extra.join(', '))
    return false
  }
  console.log(`RPC 自检通过：${declared.size} 个函数与 lib/apis/*.dart 一致`)
  return true
}

// ---------------------------------------------------------------------------
// main
// ---------------------------------------------------------------------------

const checkOnly = process.argv.includes('--check')
if (!checkAgainstDart()) process.exit(1)

if (!checkOnly) {
  const doc = buildDocument()
  writeFileSync(OUT_FILE, `${JSON.stringify(doc, null, 2)}\n`, 'utf8')
  const count = (tag) => Object.values(doc.paths).filter((item) =>
    Object.values(item)
      .filter((value) => value && typeof value === 'object' && value.tags)
      .some((op) => op.tags.includes(tag))
  ).length
  const rpcCount = Object.keys(doc.paths).filter((path) => path.startsWith('/rest/v1/rpc/')).length
  const tableCount = Object.keys(doc.paths).filter((path) => path.startsWith('/rest/v1/') && !path.startsWith('/rest/v1/rpc/')).length
  console.log(`已生成 ${OUT_FILE}`)
  console.log(`  接口总数：${Object.keys(doc.paths).length}（RPC ${rpcCount} / 表查询 ${tableCount} / 其余 ${Object.keys(doc.paths).length - rpcCount - tableCount}）`)
  console.log(`  分组：${TAGS.map((tag) => `${tag.name} ${count(tag.name)}`).join('，')}`)
}
