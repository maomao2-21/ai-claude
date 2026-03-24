# Claude Code 开发辅助命令使用指南

> 更新日期：2026-02-27

本文档介绍所有核心开发辅助命令的使用场景和方法。

---

## 命令全景

### 开发流程命令

| 命令 | 用途 | 适用场景 |
|------|------|----------|
| `/xm:create-branch` | 创建规范分支 | 开始任何新任务前 |
| `/xm:new-feature` | 开发大需求 | 复杂功能、跨模块改动 |
| `/xm:new-enhancement` | 开发小需求/局部优化 | 单模块改动、快速迭代 |
| `/xm:gitcommit` | 提交并推送代码 | 完成开发后 |

### 质量保障命令

| 命令 | 用途 | 适用场景 |
|------|------|----------|
| `/xm:cr-universal` | 代码评审 | MR 评审或本地分支评审 |
| `/xm:review-fix` | 修复 CR 问题 | 收到 Code Review 反馈后 |
| `/xm:junit-java` | 生成单元测试 | 为指定类补充测试覆盖 |

### Bug 修复命令

| 命令 | 用途 | 适用场景 |
|------|------|----------|
| `/xm:bugfix` | 快速修复本地 bug | 有日志/TraceID 的问题 |
| `/xm:bugfix-yunxiao` | 修复云效平台 bug | 测试同学提交的 bug |

### 代码理解命令

| 命令 | 用途 | 适用场景 |
|------|------|----------|
| `/xm:trace-frontend-logic` | 追踪前端业务逻辑 | 接口字段溯源、前后端对齐 |
| `/xm:analyze-code-logic` | 分析 Java 方法逻辑 | 理解复杂方法、生成飞书文档 |
| `/xm:log-enhancer` | 智能添加日志 | 为新增方法补充日志 |

---

## 一、开发流程命令

### /xm:create-branch — 创建规范分支

开始任何新任务前，先用这个命令从最新 master 拉取并创建规范分支，避免在旧代码上开发。

```bash
/xm:create-branch 实现用户登录功能
/xm:create-branch 修复订单支付失败问题
/xm:create-branch 重构数据库连接代码
```

**分支命名规则**：`类型/author/desc`

| 关键词 | 分支类型 |
|--------|----------|
| 功能、新增、添加 | `feature` |
| 修复、解决、bug | `fix` |
| 重构、优化、改进 | `refactor` |
| 文档、说明 | `docs` |
| 测试、验证 | `test` |

**执行步骤**：检查工作区 → 切换 master → 拉取最新代码 → 创建新分支

---

### /xm:new-feature — 大需求开发

适合**复杂功能、跨模块改动、需要完整技术方案**的场景。

```bash
/xm:new-feature "用户积分体系改造"
/xm:new-feature "https://feishu.cn/docs/xxx"  # 飞书链接
```

**交付物**：
- `./docs/{需求名}/impl.md` — 技术方案（功能描述、系统现状、实现关键点）
- `./docs/{需求名}/tasks.md` — 开发任务与测试计划

**工作流程**：

```
Memory 回顾 → 需求理解 → 并行探索（代码现状 + 测试数据）
→ 设计技术方案 → 用户确认 → 设计任务文档 → 用户确认
→ 并行执行 code-task-executor → 汇总结果 → 测试 → 提交
```

**核心特性**：
- 启动多个 Explore Subagent 并行探索代码现状和测试数据
- 任务按正交性分组，正交任务并行执行，有依赖的串行执行
- 测试数据来自真实数据库，不自行构造

---

### /xm:new-enhancement — 小需求/局部优化

适合**单模块改动、局部优化、快速迭代**的场景。不需要完整技术方案，直接产出任务清单和测试计划。

```bash
/xm:new-enhancement "订单列表接口增加按状态筛选"
/xm:new-enhancement "优化库存查询的缓存策略"
/xm:new-enhancement "https://feishu.cn/docs/xxx"
```

**交付物**：
- `./docs/{需求名}/tasks.md` — 任务清单 + 测试计划（合并在一个文件）

**tasks.md 结构**：

| 章节 | 内容 |
|------|------|
| 需求概述 | 3~5句话说清楚改什么、为什么改 |
| 涉及文件清单 | 精确到类名 |
| 开发任务列表 | 表格：编号/任务描述/涉及文件/优先级/依赖 |
| 接口变更说明 | 新增/变更的 HTTP/Dubbo 接口，含入参出参 |
| 测试计划 | 表格：编号/场景/前置条件/步骤/预期结果/测试数据 |

**工作流程**：

```
Memory 回顾 → 需求理解 + 疑问澄清（一次性列出所有疑问）
→ 并行探索（代码定位 + 测试数据）
→ 设计 tasks.md → 用户确认 → 写入文件
→ 并行执行 code-task-executor → 汇总结果 → 测试 → 提交
```

**与 new-feature 的区别**：

| 对比项 | new-feature | new-enhancement |
|--------|-------------|-----------------|
| 技术方案文档 | ✅ impl.md | ❌ 不需要 |
| 任务与测试计划 | ✅ tasks.md | ✅ tasks.md |
| 适用规模 | 大需求、跨模块 | 小需求、单模块 |
| 疑问澄清 | 按需 | **强制**，开始前一次性澄清 |

---

### /xm:gitcommit — 提交并推送代码

自动分析变更内容，生成规范的中文 commit message 并推送。使用 Haiku 模型，速度快。

```bash
/xm:gitcommit
```

**commit 格式**：

```
feat(scope): 主要变更描述
- 具体变更1
- 具体变更2
```

自动处理：暂存未跟踪文件 → 生成 commit message → commit → push

---

## 二、质量保障命令

### /xm:cr-universal — 代码评审

支持两种模式：对云效 MR 评审并自动发布评论，或对本地分支进行评审保存到文件。自动识别项目语言（Java/Python/JS）。

```bash
# MR 模式（结果发布到云效）
/xm:cr-universal "https://codeup.aliyun.com/.../change/255"

# 多个 MR 并行评审
/xm:cr-universal "url1,url2,url3"

# 本地模式（结果保存到文件）
/xm:cr-universal
```

**MR 模式工作流**：

```
获取 MR 详情 → 并行启动语言专用 Reviewer
→ cr-report-critic 过滤臆测性问题（原地更新报告）
→ 串行发表评论到云效
```

**评论级别**：
- 🔴 阻断级 / 🟠 严重级 → 发表行内评论
- 🟡 建议级 → 仅在报告中体现

**智能跳过**：如果 MR 最新 patchset 已有评论，自动跳过，避免重复评审。

---

### /xm:review-fix — 修复 CR 问题

收到 Code Review 反馈后，**不盲目执行**，先批判性分析问题是否真实存在，再决定是否修复。

```bash
/xm:review-fix "OrderService.calculateAmount 方法存在空指针风险，当 order 为 null 时未做判断"
```

**工作流程**：

```
回顾 Memory → 深入分析相关代码 → 判断问题是否成立
  ├── 不成立 → 向用户说明原因（AI 误报/预期行为/过度优化）
  └── 成立 → 制定修复方案 → 编写测试（异常场景 + 正常场景）
              → mvn-tester 运行测试 → openclover 检查覆盖率 → 总结
```

**测试要求**：至少两个场景——精准复现 bug 的异常场景 + 验证修复后的正常场景。

---

### /xm:junit-java — 生成单元测试

为指定 Java 类生成高质量 JUnit5 单元测试，覆盖主要路径和边界场景。

```bash
/xm:junit-java OrderService
/xm:junit-java com.example.service.UserService
```

测试数据通过 `mysql-executor` 从真实数据库获取，集成测试优先。

---

## 三、Bug 修复命令

### /xm:bugfix — 快速修复本地 Bug

```bash
# 提供错误描述
/xm:bugfix "用户下单时报空指针异常"

# 提供 TraceID（推荐，定位最精准）
/xm:bugfix "TraceID: a74e64a6b9024bf6ba2517e72b744c0f 下单失败"

# 提供错误日志
/xm:bugfix "NullPointerException at OrderService.java:156"
```

**工作流程**：

```
分析 bug 描述 → sls-log 查询日志 → 定位代码 →
生成修复方案 → 编写测试（异常 + 正常场景）→ mvn-tester 验证
```

---

### /xm:bugfix-yunxiao — 云效 Bug 自动修复

测试同学在云效提交的 bug，自动获取工作项详情、修复、并将报告回写到云效。

```bash
/xm:bugfix-yunxiao "https://devops.aliyun.com/projex/.../bug#...&openWorkitemIdentifier=xxx"
```

**三种定位策略**：

| 策略 | 条件 | 方法 |
|------|------|------|
| 策略1 | 有 TraceID | 直接查询 SLS 日志 |
| 策略2 | 有 cURL | 提取参数构建自定义 SLS 查询 |
| 策略3 | 都没有 | 代码搜索 + git 历史分析 |

**完整流程**：

```
获取工作项 → 提取 TraceID/cURL → 日志分析 → 代码定位 →
生成方案 → 用户确认 → 实施修复 → 运行测试 → 回写云效
```

---

## 四、代码理解命令

### /xm:trace-frontend-logic — 前端逻辑追踪

后端开发理解前端业务判断逻辑，输出接口与字段映射表。

```bash
/xm:trace-frontend-logic
> 什么情况下用户可以申请退款？
> 什么样的订单可以发起极速售后？
```

**核心输出**：

| 条件 | 后端接口 | 字段路径 | 值说明 |
|------|----------|----------|--------|
| 是否会员 | `GET /merchant/member-select` | `data.remainAmount` | >0 表示有余额 |
| 订单已到货 | `GET /after-sale/deliveryStatus` | `data.delivery` | 1=已到货 |

完成后可选择上传到飞书文档。

---

### /xm:analyze-code-logic — Java 方法逻辑分析

深度分析 Java 方法，重点关注 Dubbo 调用和 SQL，自动生成飞书文档。

```bash
/xm:analyze-code-logic
> OrderService.createOrder
```

**输出内容**：核心逻辑流程、Dubbo 调用列表、SQL 语句提取、飞书文档链接

全程自动化，输入方法路径后无需任何交互。

---

### /xm:log-enhancer — 智能日志增强

为 Java 代码自动添加规范日志，支持两种模式。

```bash
/xm:log-enhancer
# 然后选择：
# A. 为指定方法添加日志
# B. 为当前分支所有新增方法添加日志
```

**日志格式规范**：

```java
// 中文描述 + >>> + 关键字段
log.info("【订单创建】开始 >>> userId: {} skuId: {}", userId, skuId);
log.error("【订单创建】异常 >>> orderId: {}", orderId, e);
```

自动处理：添加 `@Slf4j` 注解、选择合适日志级别（INFO/DEBUG/ERROR）。

---

## 典型工作流

### 日常功能开发

```
/xm:create-branch 需求描述
  ↓
/xm:new-enhancement 需求描述   # 小需求
/xm:new-feature 需求描述       # 大需求
  ↓
/xm:log-enhancer               # 补充日志（可选）
  ↓
/xm:gitcommit
  ↓
/xm:cr-universal MR链接        # 自我评审或等待他人评审
```

### 处理 CR 反馈

```
/xm:review-fix "CR 反馈内容"
  ↓
/xm:gitcommit
```

### 修复测试环境 Bug

```
/xm:bugfix-yunxiao 云效链接
  ↓
/xm:gitcommit
```

---

## 使用建议

1. **有 TraceID 优先用**：定位问题最高效的方式
2. **小需求用 new-enhancement**：不要为了一个小改动写完整技术方案
3. **大需求用 new-feature**：复杂改动需要 impl.md 来对齐理解
4. **CR 前先自查**：`/xm:cr-universal` 本地模式可以在提 MR 前自我检查
5. **review-fix 要批判性思考**：不是所有 CR 建议都需要修复，先判断再行动
6. **测试数据用真实的**：所有命令都强调从数据库获取真实数据，不要自行构造

---

## Skills 快速参考

| Skill | 用途 | 被哪些命令使用 |
|-------|------|----------------|
| `sls-log` | 查询阿里云 SLS 日志 | bugfix, bugfix-yunxiao |
| `mysql-executor` | 执行 MySQL 查询 | new-feature, new-enhancement, review-fix, junit-java |
| `mvn-tester` | 运行 Maven 测试 | bugfix, review-fix |
| `openclover` | 代码覆盖率报告 | bugfix, review-fix |
| `feishu-doc-read` | 读取飞书文档 | new-feature, new-enhancement |
| `feishu-doc-write` | 写入飞书文档 | analyze-code-logic, trace-frontend-logic |
| `memory:memory-search` | 搜索项目历史决策 | new-feature, new-enhancement, review-fix |
| `list-mr-details` | 获取云效 MR 详情 | cr-universal |
| `post-mr-comments` | 发表云效 MR 评论 | cr-universal |
| `get-workitem-detail` | 获取云效工作项 | bugfix-yunxiao |
| `post-workitem-comment` | 发表云效工作项评论 | bugfix-yunxiao |
