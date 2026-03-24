---
allowed-tools: Bash(git:*), Bash(find:*), Bash(grep:*), Bash(ls:*), Bash(cat:*), Bash(echo:*), Bash(mkdir:*), Read(*), Write(*), Edit(*), MultiEdit(*), Glob(*), Task(code-task-executor), Skill(feishu-doc-read), Skill(memory:memory-search)
description: 前端功能规划与开发（Vue3 + TypeScript，基于 saas-admin 规范）：分析需求、生成技术方案和开发任务后实现代码
argument-hint: "功能需求描述或飞书链接（可含 Figma 链接）"
---

## Context

- 工作目录：!`pwd`
- 当前分支：!`git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "(空仓库)"`
- 需求输入：$ARGUMENTS

## 工作目标

基于 Figma 原型和需求文档，完成前端功能开发，确保与原型对齐、符合项目规范，最终提交可运行代码。

**最终交付物**：
- `./docs/{需求名}/impl.md` — 技术实现方案（页面结构、接口依赖、Figma 对齐要点、开发 Checklist）
- `./docs/{需求名}/tasks.md` — 开发任务文档（任务表格、分组策略、优先级与依赖关系）
- 实现代码（路由、视图、组件、i18n、类型）

---

## 工作流程

### Step 0：回顾 Memory

使用 `memory:memory-search` 搜索已有技术决策和用户偏好，避免重复踩坑。

---

### Step 1：理解需求

- 如果参数是飞书链接，使用 `feishu-doc-read` 读取文档内容
- 如果参数包含 Figma 链接，先确认 Figma MCP 已连接（见下方 Figma 授权说明），再使用 `get_design_context` 或 `get_screenshot` 获取设计稿
- 如果需求不明确，与用户沟通确认再继续

> **Figma MCP 授权说明**
>
> 使用官方 Remote MCP（HTTP + OAuth）方式对接 Figma。不同机器首次使用需完成授权：
>
> 1. 确认是否已添加 MCP 服务器（如未添加，执行一次即可）：
>    ```bash
>    claude mcp add --scope user --transport http figma https://mcp.figma.com/mcp
>    ```
> 2. 在 Claude Code 中输入 `/mcp`，选择 **figma** → 点击 **Authenticate** → 浏览器中点击 **Allow Access**
> 3. 看到 "Authentication successful. Connected to figma." 即授权完成
>
> 授权成功后，当前 session 即可使用所有 `mcp__figma__*` 工具。

---

### Step 2：提取需求名 & 准备工作目录

- 从需求中提取一个简短英文标识（如 `cabinet_dashboard`）
- 与用户确认后创建 `./docs/{需求名}/` 目录

---

### Step 3：探索系统现状（并行启动 2 个 Explore Subagent）

**Subagent A — 找参照页面**：
- 在 `src/views/` 中找功能最相似的已有页面（列表页/详情页/弹窗）
- 记录：文件路径、使用的核心 hook（`useList`/`useDetail`/`useModal`）、接口调用方式、i18n 命名空间
- 找 `src/router/router-list.ts` 中同一菜单模块下的路由配置示例

**Subagent B — 找接口与类型**：
- 在 `src/apis/wms/` 或 `src/apix/` 中找本功能相关的 API 文件和 DTO 类型
- 找 `src/enum/ExportType.ts` 中导出类型枚举（如有导出需求）
- 找相关的枚举 Map（如 `WarehouseBlock.ts`）

---

### Step 4：撰写技术实现方案 → `impl.md`

与用户确认方案内容后，写入 `./docs/{需求名}/impl.md`，包含以下章节：

#### 一、需求背景

简述功能目标和业务场景。

#### 二、页面结构

按 Figma 原型描述页面布局：筛选区 / 统计卡片 / Tab 切换 / 表格列 / 操作按钮，并注明每块使用的组件规范。

#### 三、接口依赖

列出所有调用的接口：

| 接口名 | 请求 DTO | 响应 DTO | 调用时机 |
|--------|---------|---------|---------|
| `xxxPageQNet` | `XxxPageReqDTO` | `XxxPageResDTO` | 列表查询 |
| `xxxStatisticsQNet` | `{ warehouseNo, zoneId }` | `XxxStatisticsResDTO` | 筛选变更时 |
| `xxxExportNet` | 同列表参数 | — | 点击导出 |

#### 四、Figma 对齐要点

- 列宽：从 Figma 坐标差值得出，逐列列举
- 新增原型外字段/按钮：标注原因与影响
- 原型与接口能力冲突：记录差异处理方式

#### 五、开发 Checklist

- [ ] 全局组件（`@xm-fe/xm-pc-base`、`ant-design-vue`）零 import，直接在 template/tsx 中使用
- [ ] 接口调用全部用 `.then()` 链式，无 `try/catch`
- [ ] `a-table` 设置了 `:scroll="{ x: ... }"` 且值基于 Figma 列宽合计
- [ ] 操作列使用 TSX 定义，`fixed: 'right'`，明确 `width`
- [ ] 所有文案走 i18n，zh-CN.ts / en-US.ts 词条成对补全
- [ ] 路由配置了 `meta: { keepAlive: true }`（列表页必须）
- [ ] 导出功能：`exportType` 必传，"查看已导出列表"跳转下载中心（`goExportReport`）
- [ ] 数值计算使用 `@xm-fe/xm-base` 的 `number` 工具
- [ ] 未擅自增加 Figma 原型外的字段 / 卡片 / 按钮

---

### Step 5：撰写开发任务文档 → `tasks.md`

基于 `impl.md` 设计开发任务，写入 `./docs/{需求名}/tasks.md`，包含以下章节：

#### 一、任务列表

| 任务ID | 任务名称 | 任务描述 | 涉及文件 | 优先级 | 依赖 |
|--------|----------|---------|---------|--------|------|
| T-01 | 路由注册 | 在 `router-list.ts` 对应菜单模块下新增路由，配置 `keepAlive: true` | `src/router/router-list.ts` | 高 | — |
| T-02 | i18n 词条 | 在 `zh-CN.ts` / `en-US.ts` 补全所有页面文案 | `src/i18n/locales/zh-CN.ts`<br>`src/i18n/locales/en-US.ts` | 高 | — |
| T-03 | 接口封装（如需） | 封装 API 调用函数和 DTO 类型 | `src/apis/wms/api/xxx/`<br>`src/apis/wms/types/` | 高 | — |
| T-04 | 页面主文件 | 实现列表页：`useList` + `SCustomFilter` + `a-table` | `src/views/.../index.vue` | 高 | T-01/T-02/T-03 |
| T-05 | 子组件（如有） | 抽离统计卡片等独立子组件 | `./components/Xxx.vue` | 中 | T-04 |

#### 二、并行分组策略

**正交性判断**（并行前必须确认）：

| 检查项 | 正交（可并行） | 不正交（必须串行） |
|--------|--------------|-----------------|
| 修改文件 | 完全不同文件集合 | 任何文件重叠 |
| 依赖关系 | 无相互 import | A 是 B 的依赖 |
| 代码位置 | 不同目录/模块 | 同一 .vue 文件 |

**分组示例**：
```
分组A（并行）: T-01 路由 + T-02 i18n 词条
分组B（并行）: T-03 接口封装
分组C（串行，依赖A+B）: T-04 页面主文件
分组D（串行，依赖C）: T-05 子组件
```

---

### Step 6：实现（用户批准 tasks.md 后开始）

严格按照 `tasks.md` 中的分组策略，为每个正交分组启动一个 `code-task-executor` subagent 并行执行。

**Subagent 调用格式**：

```
subagent_type: "code-task-executor"
prompt: |
  ## 分组名称：{名称}
  ## 工作目录：{pwd 输出的绝对路径}

  ### 项目规范（必须遵守）
  - 全局组件无需 import（@xm-fe/xm-pc-base、ant-design-vue）
  - 接口调用用 .then()，禁止 try/catch
  - 文案全走 i18n，禁止硬编码中文
  - 列表页：useList + SCustomFilter + a-table
  - 详情页：useDetail + SDetailCard + CardLayout
  - 弹窗：useModal

  ### 任务列表
  1. {任务详细描述，含文件路径和具体内容}
  ...

  ### 只能修改以下文件
  {文件列表}
```

收集所有 subagent 执行结果，汇总改动文件与执行状态；如有失败，分析是否影响其他分组再决定是否人工介入。

---

### Step 7：验收

- 对照 `impl.md` 中的 Checklist 逐项确认
- 确认无 ESLint error：`npx eslint {新增文件路径} --max-warnings 0`
- 有 Figma MCP 连接时，截图与原型对比关键页面

---

### Step 8：提交代码

验收通过后使用 `xm:gitcommit` 提交。

---

## 项目规范速查（来自 AGENTS.md）

| 场景 | 规范 |
|------|------|
| 列表页 | `useList` + `SCustomFilter` + `a-table`，`scroll.x` 必填 |
| 详情页 | `useDetail` + `SDetailCard` + `CardLayout` |
| 弹窗 | 统一 `useModal`，不手写 `<a-modal>` 管理显隐 |
| 操作列 | TSX 定义，`fixed: 'right'`，明确 `width` |
| 接口调用 | `.then()` 链式，无全局兜底 `catch` |
| 文案 | 全部 i18n，禁止页面硬编码中文 |
| 数值计算 | `@xm-fe/xm-base` 的 `number` |
| 导出 | `exportType` 必传 + `goExportReport` 入口 |
| 列宽 | Figma 坐标差值，不用经验值 |
| 全局组件 | 无需 import，直接用 |

## 注意事项

- 前端无 SQL 测试数据步骤，测试以页面视觉和交互验收为准
- `src/apis`、`src/apix` 为代码生成目录，如需修改必须在 `impl.md` 中标注原因
- 联动请求（如统计数据）优先挂在 `onSearch` 触发，Tab 切换是否触发按 Figma 明确约束执行
- 多租户导出类型在页面显式映射，禁止隐式猜测
- 严格遵循实现方案，不自行添加方案外的功能、文件或修改无关文件
