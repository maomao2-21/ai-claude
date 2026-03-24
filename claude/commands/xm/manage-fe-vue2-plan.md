---
allowed-tools: Bash(git:*), Bash(find:*), Bash(grep:*), Bash(ls:*), Bash(cat:*), Bash(echo:*), Bash(mkdir:*), Read(*), Write(*), Edit(*), MultiEdit(*), Glob(*), Task(code-task-executor), Skill(feishu-doc-read), Skill(memory:memory-search), Skill(xm:import-api)
description: manage 项目功能规划与开发（Vue2 + view-design）：分析需求、生成技术方案和开发任务后实现代码
argument-hint: "功能需求描述或飞书链接"
---

## Context

- 工作目录：!`pwd`
- 当前分支：!`git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "(空仓库)"`
- 需求输入：$ARGUMENTS

## 工作目标

基于需求文档，完成 manage 项目的前端功能开发，确保符合项目规范，最终提交可运行代码。

**最终交付物**：
- `./docs/{需求名}/impl.md` — 技术实现方案（页面结构、接口依赖、开发 Checklist）
- `./docs/{需求名}/tasks.md` — 开发任务文档（任务表格、分组策略、优先级与依赖关系）
- 实现代码（路由、视图、组件、API 封装）

---

## 工作流程

### Step 0：回顾 Memory

使用 `memory:memory-search` 搜索已有技术决策和用户偏好，避免重复踩坑。

---

### Step 1：理解需求

- 如果参数是飞书链接，使用 `feishu-doc-read` 读取文档内容
- 如果需求不明确，与用户沟通确认再继续

---

### Step 2：提取需求名 & 准备工作目录

- 从需求中提取一个简短英文标识（如 `order_management`）
- 与用户确认后在 manage 项目根目录创建 `./docs/{需求名}/` 目录

---

### Step 3：导入接口（如需要）

**判断是否需要导入接口**：
- 如果需求涉及新的后端服务接口，且接口尚未在 `src/apix/` 中生成
- 询问用户是否有 Apifox 或 OpenAPI 导出 URL
- 如果有，使用 `xm:import-api` skill 导入接口：
  ```
  /xm:import-api <OpenAPI URL>
  ```
- 导入成功后，记录生成的接口文件路径，供后续步骤使用

---

### Step 4：探索系统现状（并行启动 2 个 Explore Subagent）

**Subagent A — 找参照页面**：
- 在 manage 项目中找功能最相似的已有页面
- 记录：文件路径、使用的核心组件（iView 组件）、接口调用方式
- 找 `src/router/router-table.js` 中同一模块下的路由配置示例

**Subagent B — 找接口与类型**：
- 在 `src/apix/` 中找本功能相关的 API 文件
- 找相关的枚举定义（`src/enum/`）
- 找相关的自定义插件（`src/plugins/`）

---

### Step 5：撰写技术实现方案 → `impl.md`

与用户确认方案内容后，写入 manage 项目的 `./docs/{需求名}/impl.md`，包含以下章节：

#### 一、需求背景

简述功能目标和业务场景。

#### 二、页面结构

描述页面布局：筛选区 / 统计卡片 / Tab 切换 / 表格列 / 操作按钮，并注明每块使用的 iView 组件。

#### 三、接口依赖

列出所有调用的接口：

| 接口名 | 请求参数 | 响应数据 | 调用时机 |
|--------|---------|---------|---------|
| `xxxListNet` | `{ page, size }` | `{ list, total }` | 列表查询 |
| `xxxDetailNet` | `{ id }` | `{ ... }` | 详情查询 |
| `xxxExportNet` | 同列表参数 | — | 点击导出 |

#### 四、开发 Checklist

- [ ] 使用 view-design (iView) 组件，无需额外 import 全局组件
- [ ] 接口调用使用 `$axios` 或 `net` 工具
- [ ] 表格使用 `<Table>` 组件，设置合理的列宽
- [ ] 操作列使用 `render` 函数或 slot，`fixed: 'right'`
- [ ] 所有文案考虑国际化需求
- [ ] 路由配置在 `router-table.js` 中
- [ ] 导出功能使用 `$download` 工具
- [ ] 数值计算使用 `@xm-fe/xm-base` 的 `number` 工具
- [ ] 复用现有 plugins（如 `admin-select`、`area-select` 等）

---

### Step 6：撰写开发任务文档 → `tasks.md`

基于 `impl.md` 设计开发任务，写入 manage 项目的 `./docs/{需求名}/tasks.md`，包含以下章节：

#### 一、任务列表

| 任务ID | 任务名称 | 任务描述 | 涉及文件 | 优先级 | 依赖 |
|--------|----------|---------|---------|--------|------|
| T-01 | 路由注册 | 在 `router-table.js` 中新增路由配置 | `src/router/router-table.js` | 高 | — |
| T-02 | 接口封装（如需） | 在 `apix/` 中封装 API 调用函数 | `src/apix/xxx/` | 高 | — |
| T-03 | 页面主文件 | 实现列表页：筛选 + `<Table>` | `src/views/.../index.vue` | 高 | T-01/T-02 |
| T-04 | 子组件（如有） | 抽离独立子组件 | `./components/Xxx.vue` | 中 | T-03 |

#### 二、并行分组策略

**正交性判断**（并行前必须确认）：

| 检查项 | 正交（可并行） | 不正交（必须串行） |
|--------|--------------|-----------------|
| 修改文件 | 完全不同文件集合 | 任何文件重叠 |
| 依赖关系 | 无相互 import | A 是 B 的依赖 |
| 代码位置 | 不同目录/模块 | 同一 .vue 文件 |

**分组示例**：
```
分组A（并行）: T-01 路由 + T-02 接口封装
分组B（串行，依赖A）: T-03 页面主文件
分组C（串行，依赖B）: T-04 子组件
```

---

### Step 7：实现（用户批准 tasks.md 后开始）

严格按照 `tasks.md` 中的分组策略，为每个正交分组启动一个 `code-task-executor` subagent 并行执行。

**Subagent 调用格式**：

```
subagent_type: "code-task-executor"
prompt: |
  ## 分组名称：{名称}
  ## 工作目录：/Users/xiaosa/work/manage

  ### 项目规范（必须遵守）
  - 使用 view-design (iView) 组件
  - 接口调用用 $axios 或 net 工具
  - 表格使用 <Table> 组件
  - 复用现有 plugins（admin-select、area-select 等）
  - 数值计算使用 @xm-fe/xm-base 的 number 工具

  ### 任务列表
  1. {任务详细描述，含文件路径和具体内容}
  ...

  ### 只能修改以下文件
  {文件列表}
```

收集所有 subagent 执行结果，汇总改动文件与执行状态；如有失败，分析是否影响其他分组再决定是否人工介入。

---

### Step 8：验收

- 对照 `impl.md` 中的 Checklist 逐项确认
- 确认无 ESLint error：`npx eslint {新增文件路径} --max-warnings 0`
- 有 Figma MCP 连接时，截图与原型对比关键页面

---

### Step 9：提交代码

验收通过后使用 `xm:gitcommit` 提交。

---

## 项目规范速查

| 场景 | 规范 |
|------|------|
| UI 框架 | view-design (iView) 4.6.1 |
| 表格 | `<Table>` 组件，合理设置列宽 |
| 表单 | `<Form>` + `<FormItem>` |
| 弹窗 | `<Modal>` 组件 |
| 操作列 | `render` 函数或 slot，`fixed: 'right'` |
| 接口调用 | `$axios` 或 `net` 工具 |
| 数值计算 | `@xm-fe/xm-base` 的 `number` |
| 导出 | `$download` 工具 |
| 路由配置 | `src/router/router-table.js` |
| API 定义 | `src/apix/` 目录 |
| 自定义插件 | `src/plugins/` 目录（复用现有） |

## 注意事项

- manage 项目使用 Vue 2 + view-design，与 Vue 3 + Ant Design 有较大差异
- `src/apix/` 为代码生成目录，如需修改必须在 `impl.md` 中标注原因
- 优先复用 `src/plugins/` 中的现有组件（如 admin-select、area-select 等）
- 路由配置在 `router-table.js` 中，注意保持格式一致
- 严格遵循实现方案，不自行添加方案外的功能、文件或修改无关文件
