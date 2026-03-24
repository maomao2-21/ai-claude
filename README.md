# 🚀 AI Code Agent Toolkit

> **让 AI 深度理解你的项目，成为真正的编程伙伴**

一个为企业级开发团队设计的 **AI 编程助手工具集**，深度集成 Claude Code，通过智能 Subagent 架构实现代码评审、测试生成、文档管理的全流程自动化。

---

## 🎯 核心能力一览

| 能力                | 描述                                             | 关键特性                                   |
| ------------------- | ------------------------------------------------ | ------------------------------------------ |
| **🔍 智能代码评审** | 多语言 Subagent 并行分析，支持云效 MR 和本地分支 | 时间戳增量评审、自动过滤臆测问题、行内评论 |
| **🧪 单元测试生成** | 基于项目上下文生成可编译运行的 JUnit 5 测试      | 真实 Bean 注入、自动定位 Application.java  |
| **📝 文档自动化**   | 飞书文档读写（Skills）、Javadoc 生成             | Markdown ↔ 飞书 Block 双向转换             |
| **🛠️ 代码生成**     | DDL → CRUD 全套代码、项目架构分析                | 遵循 DDD 分层、自动识别技术栈              |
| **📦 Git 工作流**   | 智能 Commit、分支创建、代码提交                  | 中文 Conventional Commits                  |

---

## 🏗️ 系统架构

```mermaid
graph TD
    User[开发者] -->|/xm:命令| Coordinator[CR-Universal 协调器]

    Coordinator -->|语言检测| Detector{自动识别}
    Detector -->|Java| JavaAgent[🤖 Java Subagent<br/>DDD + MyBatis + Dubbo]
    Detector -->|Python| PyAgent[🤖 Python Subagent<br/>FastAPI + ORM]
    Detector -->|JS/Vue| JSAgent[🤖 JS Subagent<br/>Vue + 前端规范]

    JavaAgent --> Output[评审报告]
    PyAgent --> Output
    JSAgent --> Output

    Output -->|MR模式| CloudComment[云效行内评论]
    Output -->|本地模式| LocalMD[本地 Markdown]
```

### 核心设计理念

- **Subagent 并行编排**：多个 MR 同时评审，单个失败不影响整体
- **Skills 复用**：`list-mr-details`、`post-mr-comments` 等原子能力可组合使用
- **智能跳过**：基于时间戳判断是否需要重新评审，避免重复工作
- **问题甄别**：过滤 AI 臆测性建议，只输出可验证的真实问题

---

## ⚡ 快速开始

### 一键安装

```bash
# macOS / Linux
./setup_claude_code.sh

# Windows PowerShell
.\setup_claude_code.ps1
```

安装完成后，使用 `claude` 启动带有全套命令的 Claude Code 环境。

---

## 📋 命令大全

所有命令以 `/xm:` 开头，确保命名空间隔离。

### 🔍 代码评审类

| 命令                     | 功能                     | 使用场景                                                       |
| ------------------------ | ------------------------ | -------------------------------------------------------------- |
| `/xm:cr-universal`       | **通用代码评审（推荐）** | 自动识别语言（Java/Python/JS），支持 MR 批量评审和本地分支评审 |
| `/xm:analyze-code-logic` | 代码逻辑分析             | 深度理解复杂业务逻辑，追踪调用链                               |
| `/xm:log-enhancer`       | 日志增强                 | 为代码添加规范化日志                                           |

**cr-universal 特性**：

- 🔄 **双模式**：提供 MR 链接则评审 MR 并发布评论，不提供则评审本地分支
- ⏭️ **智能跳过**：已评审过的 MR 版本自动跳过
- 🎯 **问题甄别**：过滤臆测性建议，只保留可验证的真实问题（NPE、类型转换、SQL 注入等）

### 🧪 测试生成类

| 命令                        | 功能                      | 使用场景                     |
| --------------------------- | ------------------------- | ---------------------------- |
| `/xm:junit-java`            | **生成 JUnit 5 单元测试** | 为指定类生成可编译运行的测试 |
| `/xm:junit-openclover-java` | JUnit 5 + 覆盖率报告      | 生成测试并统计覆盖率         |
| `/xm:junit5-migration`      | JUnit 4 → 5 批量迁移      | 自动处理注解和断言迁移       |

**junit-java 特性**：

- 🎯 自动定位 `Application.java`，确保测试类放在正确包路径
- 🚫 **禁止 Mock Bean**：使用 `@Autowired` 注入真实依赖，贴近生产环境
- ✅ 自动运行 `mvn test` 验证测试可执行

### 🛠️ 代码生成类

| 命令                 | 功能                | 使用场景                                   |
| -------------------- | ------------------- | ------------------------------------------ |
| `/xm:ddl-to-service` | DDL → CRUD 全套代码 | 根据建表语句生成 Controller/Service/Mapper |
| `/xm:setup-java`     | 分析项目架构        | 生成 `CLAUDE.md` 项目上下文文件            |
| `/xm:init-tech-docs` | 初始化技术文档      | 创建标准技术文档目录结构                   |
| `/xm:prd-to-context` | PRD → 项目上下文    | 将需求文档转换为开发上下文                 |
| `/xm:prd-analyze`    | 分析 PRD 文档质量   | 识别需求遗漏和歧义                         |

### 📝 文档与注释类

| 命令                     | 功能                    | 使用场景               |
| ------------------------ | ----------------------- | ---------------------- |
| `/xm:javadoc-and-commit` | 生成 Javadoc 注释并提交 | 为 Java 类添加标准注释 |
| `/xm:spec-driven-dev`    | 规格驱动开发            | 基于规格说明生成代码   |
| `/xm:create-command`     | 创建自定义命令          | 快速创建新的 /xm: 命令 |

> 💡 飞书文档读写请直接使用 Skills：`bash ~/.claude/skills/feishu-doc-read/run.sh URL`

### 📦 Git 工作流类

| 命令                | 功能              | 使用场景                           |
| ------------------- | ----------------- | ---------------------------------- |
| `/xm:gitcommit`     | **智能 Git 提交** | 自动分析变更生成中文 Commit 并推送 |
| `/xm:create-branch` | 创建规范分支      | 按团队规范创建功能分支             |
| `/xm:new-feature`   | 新功能开发流程    | 引导式新功能开发                   |
| `/xm:bugfix`        | Bug 修复流程      | 引导式 Bug 修复                    |

---

## 🔧 Skills 列表

Skills 是 AI 可调用的原子能力模块，命令可以组合使用多个 Skills。

| Skill                  | 功能                    | 调用方式                                                             |
| ---------------------- | ----------------------- | -------------------------------------------------------------------- |
| `feishu-doc-read`      | 读取飞书文档转 Markdown | `bash ~/.claude/skills/feishu-doc-read/run.sh URL`                   |
| `feishu-doc-write`     | 写入内容到飞书文档      | `bash ~/.claude/skills/feishu-doc-write/run.sh`                      |
| `list-mr-details`      | 获取云效 MR 详情        | `bash ~/.claude/skills/list-mr-details/scripts/get_mr_detail.sh URL` |
| `post-mr-comments`     | 发布 MR 评论            | `bash ~/.claude/skills/post-mr-comments/post_comment.sh`             |
| `draw-mermaid-diagram` | 生成 Mermaid 图表       | 支持 21 种图表类型                                                   |
| `tech-design`          | 技术方案模板            | 标准化技术设计文档                                                   |

> 💡 所有 Skills 采用 **Bash 优先调用模式**，首次运行自动安装依赖。

---

## ⚙️ 环境配置

在 `~/.zshrc` 或 `~/.bashrc` 中配置以下环境变量：

### 必填配置

```bash
# 阿里云 CodeUp 访问 (用于 MR 评审)
export ALIBABA_CLOUD_ACCESS_KEY_ID="your_ak"
export ALIBABA_CLOUD_ACCESS_KEY_SECRET="your_sk"

# LLM 服务配置
export XM_LLM_API_KEY="your_api_key"
export XM_LLM_BASE_URL="https://your-llm-endpoint/v1"
export XM_LLM_MODEL="your-model"
```

### 可选配置

```bash
# 飞书集成
export WIKI_FEISHU_APP_ID="your_feishu_app_id"
export WIKI_FEISHU_APP_SECRET="your_feishu_app_secret"

# 评审控制
export XM_NEED_COMMENT="true"                      # 自动发送评论到云效
export MR_REVIEW_EXCLUDE_PATTERNS="*Test.java,*.md" # 排除文件模式
```

---

## 📁 项目结构

```
ai-code-review/
├── claude/
│   ├── commands/xm/          # 自定义命令 (/xm:xxx)
│   │   ├── cr-universal.md       # 通用代码评审
│   │   ├── junit-java.md         # JUnit 测试生成
│   │   ├── ddl-to-service.md     # DDL 转 CRUD
│   │   └── ...
│   ├── agents/               # Subagent 定义
│   │   ├── code-reviewer-java.md
│   │   ├── code-reviewer-python.md
│   │   └── code-reviewer-javascript.md
│   └── skills/               # 可复用能力模块
│       ├── feishu-doc-read/      # 飞书文档读取
│       ├── feishu-doc-write/     # 飞书文档写入
│       ├── list-mr-details/      # MR 详情获取
│       ├── post-mr-comments/     # MR 评论发布
│       └── ...
├── setup_claude_code.sh      # Claude Code 一键安装
└── cr-universal-architecture.md  # 架构设计文档
```

---

## 📚 进阶文档

| 文档                                                       | 说明                                   |
| ---------------------------------------------------------- | -------------------------------------- |
| [CR-Universal 架构设计](./cr-universal-architecture.md)    | 代码评审系统的完整技术架构             |
| [命令开发指南](./Claude-Code-Commands开发指南.md)          | 如何开发自定义命令                     |
| [Skills 开发指南](./Claude-Code-Skills-开发指南.md)        | 如何开发丝滑的 Skills（Bash 优先模式） |
| [一键配置详细指南](./一键配置Claude%20Code_2025-12.md) | 完整安装配置说明                       |

---

## 🤝 贡献指南

| 贡献类型     | 位置                               | 说明                       |
| ------------ | ---------------------------------- | -------------------------- |
| 新增命令     | `claude/commands/xm/*.md`          | Markdown 格式定义工作流    |
| 新增 Skill   | `claude/skills/*/`                 | 包含 `SKILL.md` + `run.sh` |
| 新增语言支持 | `claude/agents/code-reviewer-*.md` | Subagent 定义              |

---

> **Maintainer**: Xianmu Tech Team | Powered by Anthropic Claude & Google Gemini
