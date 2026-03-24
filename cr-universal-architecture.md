# CR-Universal 通用代码评审命令架构文档

## 1. 系统概述

CR-Universal 是一个智能代码评审协调系统，支持对云效合并请求（MR）进行批量代码评审，同时也支持本地分支评审。系统通过自动识别项目语言，协调多个语言专用的 Subagent 进行并行分析，实现高效的代码审查流程。

### 1.1 核心能力

- **多语言支持**：自动识别 Java/Python/JavaScript 项目
- **双模式运行**：MR 模式（云端评审）和本地模式（本地评审）
- **智能调度**：基于语言类型并行启动对应的 Subagent
- **智能跳过**：通过时间戳对比避免重复评审
- **分层评论**：行内评论（针对性问题）+ 全局评论（完整报告）

---

## 2. 系统架构

### 2.1 整体架构图

```mermaid
flowchart TB
    subgraph UserLayer["用户输入层"]
        Input[用户输入<br/>MR URLs 或 本地分支]
    end

    subgraph Coordinator["CR-Universal 协调器<br/>(主命令执行层)"]
        ModeCheck{模式判断}
        MRMode[MR 模式]
        LocalMode[本地模式]
    end

    subgraph SkillsLayer["Skills 集成层"]
        ListMR["list-mr-details<br/>获取MR详情"]
        PostMR["post-mr-comments<br/>发布评论"]
        ContextAware["预填充上下文<br/>(环境/语言/分支检测)"]
        LocalReview["本地评审流程"]
    end

    subgraph SubagentLayer["Subagent 并行编排层<br/>(语言专用评审子代理)"]
        JavaAgent[code-reviewer-java<br/>• Java 深度分析<br/>• MyBatis SQL<br/>• Dubbo 调用链]
        PythonAgent[code-reviewer-python<br/>• Python 深度分析<br/>• ORM 查询分析<br/>• 框架规范检查]
        JSAgent[code-reviewer-javascript<br/>• JavaScript/Vue 分析<br/>• Vue 组件审查<br/>• 前端代码规范]
    end

    subgraph ResultLayer["评审结果汇聚层"]
        MRInfo[MR 详情获取]
        SkipCheck["跳过判断<br/>(时间戳对比)"]
        ResultCollect[结果文件收集]
        CommentStrategy[评论发布策略]
    end

    subgraph OutputLayer["输出发布层"]
        GlobalComment[云效全局评论]
        InlineComment["行内评论<br/>(严重问题)"]
        LocalReport[本地 Markdown 报告]
    end

    Input --> ContextAware
    ContextAware --> ModeCheck
    ModeCheck -->|提供 MR URLs| MRMode
    ModeCheck -->|无参数| LocalMode

    MRMode --> ListMR
    MRMode --> PostMR

    LocalMode --> LocalReview

    ListMR --> MRInfo
    ContextAware --> SkipCheck
    MRInfo --> SkipCheck

    SkipCheck -->|需要评审| ParallelRoute
    SkipCheck -->|跳过| ResultCollect

    ParallelRoute[并行调度]
    ParallelRoute --> JavaAgent
    ParallelRoute --> PythonAgent
    ParallelRoute --> JSAgent

    JavaAgent --> ResultCollect
    PythonAgent --> ResultCollect
    JSAgent --> ResultCollect

    ResultCollect --> CommentStrategy

    CommentStrategy --> GlobalComment
    CommentStrategy --> InlineComment
    CommentStrategy --> LocalReport

    style Coordinator fill:#e1f5ff
    style SkillsLayer fill:#fff4e6
    style SubagentLayer fill:#ffe6e6
    style ResultLayer fill:#e6ffe6
    style OutputLayer fill:#f3e6ff
```

---

## 3. 核心设计模式

### 3.1 Subagent 编排模式

#### 设计思想

系统采用**多 Subagent 并行协作**模式，将评审任务按语言类型拆分，由专用的 Subagent 负责深度分析，主协调器负责任务调度和结果汇总。

#### 执行流程

```mermaid
flowchart TD
    %% 定义节点样式
    classDef step fill:#f9f9f9,stroke:#333,stroke-width:1px,align:left;
    classDef action fill:#e1f5fe,stroke:#0277bd,stroke-width:2px;
    classDef parallel fill:#fff9c4,stroke:#fbc02d,stroke-width:1px,stroke-dasharray: 5 5;

    %% 主流程开始
    Start[用户输入及环境上下文] --> Step0

    Step0[步骤 0: 预填充上下文 Pre-fill<br/>- 检测项目语言 Java/Python/JS<br/>- 检测当前/目标分支<br/>- 检测自定义规则 code_review_rules]:::step
    Step0 --> Step1

    Step1[步骤 1: 获取 MR 详情 list-mr-details]:::step
    Step1 --> Step2

    Step2[步骤 2: 智能跳过判断<br/>- 比较 latestPatchset.create_time<br/>- 和 latestComment.comment_time]:::step
    Step2 --> Step3

    Step3[步骤 3: 并行启动 Subagent<br/>- 基于步骤 0 检测到的语言<br/>- 应用自定义规则 若存在]:::action
    
    %% 并行分支
    Step3 --> SubTask1
    Step3 --> SubTask2

    subgraph ParallelExecution [并行执行阶段]
        direction TB
        SubTask1[MR #255 Java<br/>code-reviewer -java<br/>后台运行]:::parallel
        SubTask2[MR #256 Java<br/>code-reviewer -java<br/>后台运行]:::parallel
    end

    SubTask1 --> Step4
    SubTask2 --> Step4

    %% 汇聚与结束
    Step4[步骤 4: 等待所有 Subagent 完成<br/>- 收集 ./code_review/mr_*.md]:::step
    Step4 --> Step5

    Step5[步骤 5: 发布评论 post-mr-comments<br/>- 行内评论 阻断/严重级<br/>- 全局评论 完整报告]:::action
```    

#### 关键优势

1. **并行加速**：多个 MR 同时评审，不受语言差异影响
2. **专业深度**：每个 Subagent 专注于特定语言生态（Java 专注 MyBatis/Dubbo，Python 专注 Django/FastAPI）
3. **容错隔离**：单个 Subagent 失败不影响其他 MR
4. **可扩展性**：新增语言只需添加新的 Subagent，无需修改主流程

### 3.2 Skills 集成模式

系统深度集成了两个专业技能：

#### Skill 1: list-mr-details

**职责**：获取云效 MR 的完整元信息

**核心价值**：

- 提供源分支信息，用于语言识别
- 提供 latestPatchset 和 latestComment，用于智能跳过判断

#### Skill 2: post-mr-comments

**职责**：向云效 MR 发表代码评审评论

**核心价值**：

- 抽象云效 API 调用细节
- 支持两种评论类型的统一接口
- 自动处理认证和错误重试

### 3.3 智能跳过机制

#### 核心逻辑

通过比较 MR 的最新版本提交时间和最新 AI 评审评论时间，判断是否需要重新评审。

```
IF latestComment.comment_time >= latestPatchset.create_time:
    跳过评审（已有最新评审）
ELSE:
    执行评审（用户提交了新版本）
```

#### 核心价值

1. **避免重复工作**：用户修改小问题后不提交新版本，无需重新评审
2. **保持一致性**：每次评审都生成记录文件，便于追溯
3. **用户友好**：清晰告知跳过原因和如何触发重新评审

---

## 4. 技术亮点与创新点

### 4.1 Subagent 编排创新

**创新点 1: 语言感知的动态调度**

传统代码审查工具通常采用通用规则或固定语言配置，而 CR-Universal 实现了：

- **任务级一次性检测**：利用 slash command 的预填充能力，在命令启动时一次性检测项目语言
- **精准 Subagent 路由**：根据预检测结果，动态调度对应语言的专用 Subagent
- **同构并行处理**：识别到同一次任务中的 MR 属于同一仓库，因此使用相同的语言 Subagent 并行处理

**创新点 2: 并行执行模型**

- **真并行**：在同一个消息中发送多个 Task 调用，利用 Claude Code 的并发执行能力
- **后台运行**：使用 `run_in_background=true` 标志，避免阻塞主流程
- **结果聚合**：使用 `TaskOutput` 收集所有 Subagent 的输出

### 4.2 Skills 生态集成

**创新点 3: 技能复用与组合**

- **list-mr-details Skill**：封装了云效 API 调用复杂性
- **post-mr-comments Skill**：抽象评论发布逻辑
- **组合价值**：主协调器不需要关心云效 API 细节，专注于任务编排

**创新点 4: 智能跳过逻辑**

- **时间戳对比**：精确比较最新版本提交时间和最新 AI 评审时间
- **增量评审**：仅当用户提交新版本时才触发重新评审
- **完整记录**：即使跳过评审也生成记录文件

### 4.3 分层评论策略

**创新点 5: 问题分级评论**

系统将评审问题分为 4 个等级，并采用不同的评论策略：

| 问题等级  | 评论方式            | 目的                   |
| --------- | ------------------- | ---------------------- |
| 🔴 阻断级 | 行内评论 + 全局报告 | 阻止合入，必须立即修复 |
| 🟠 严重级 | 行内评论 + 全局报告 | 强烈建议修复           |
| 🟡 一般级 | 仅全局报告          | 建议优化               |
| 🟢 优秀级 | 仅全局报告          | 表扬和保持             |

**创新点 6: 双模式架构**

- **MR 模式**：面向云效平台，自动发布评论到云端
- **本地模式**：面向本地开发，保存 Markdown 报告到本地
- **统一接口**：两种模式使用相同的 Subagent，仅输出方式不同

**创新点 7: 上下文感知执行**

- **预填充机制**：利用 `!`bash command`` 语法，在 prompt 填充阶段就自动获取环境信息（pwd, branch, language）
- **零交互体验**：无需用户手动输入语言类型或分支信息，系统自动感知

**创新点 8: 仓库级配置扩展**

- **自定义规则支持**：自动检测仓库根目录的 `code_review_rules.md`
- **动态注入**：若存在自定义规则文件，自动将其作为上下文注入到 Subagent 中
- **无需侵入代码**：仅需添加一个 Markdown 文件即可改变评审标准

---

## 5. 扩展性与未来演进

### 5.1 当前架构的扩展性

1. **新增语言支持**：只需添加新的 `code-reviewer-{language}` Subagent
2. **新增评论平台**：可以抽象出 `CommentPoster` 接口，支持 GitHub/GitLab
3. **新增评审规则**：Subagent 内部可扩展，不影响主协调器

### 5.2 未来演进方向

#### 方向 1: 增量评审优化

- **文件级增量**：识别本次修改的具体文件，仅评审变更部分
- **差异级增量**：基于 git diff，仅评审新增或修改的代码行

#### 方向 2: 学习型 Subagent

- **历史学习**：Subagent 可以学习团队的历史评审偏好
- **规则库**：建立可配置的规则库，支持团队自定义评审标准

#### 方向 3: CI/CD 集成

- **流水线集成**：作为 GitLab CI/GitHub Action 自动运行
- **阻断合入**：当存在阻断级问题时，自动阻断 MR 合并
- **评分系统**：为每个 MR 生成代码质量评分

---

## 6. 总结

CR-Universal 是一个创新的代码评审协调系统，其核心价值在于：

1. **Subagent 并行编排**：通过语言感知的动态调度和真并行执行，大幅提升评审效率
2. **Skills 生态集成**：深度集成 list-mr-details 和 post-mr-comments 两个专业技能
3. **智能跳过机制**：基于时间戳的增量评审逻辑，避免重复工作
4. **双模式架构**：支持云端和本地两种场景，满足不同工作流需求
5. **分层评论策略**：问题分级 + 差异化评论，提升评审精准度和可读性

系统设计遵循了以下原则：

- **单一职责**：每个 Subagent 专注于一种语言的深度分析
- **开放封闭**：新增语言或平台时，只需扩展 Subagent 或 Skill
- **依赖倒置**：主协调器依赖 Skills 和 Subagents 的抽象接口
- **容错设计**：单点失败不影响整体流程，并提供本地备份方案

这个架构为未来的扩展（增量评审、学习型 Subagent、CI/CD 集成）奠定了坚实的基础。
