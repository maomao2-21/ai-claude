# 🚀 一键配置Claude Code 2026-01

本文档将指导您如何在团队中快速安装和配置Claude Code及相关工具，包括自定义Commands、Skills和Agents。

## 📋 目录

1. [系统要求](#系统要求)
2. [一键安装脚本](#一键安装脚本)
3. [安装后配置](#安装后配置)
4. [自定义Commands详解](#自定义commands详解)
5. [Skills功能详解](#skills功能详解)
6. [Agents代理详解](#agents代理详解)
7. [快速启动命令](#快速启动命令)
8. [常见问题](#常见问题)
9. [更新与维护](#更新与维护)

## 🔧 系统要求

### 必需环境
- **Node.js**: 版本 >= 16.0.0
- **npm**: 版本 >= 8.0.0
- **Git**: 用于版本控制
- **操作系统**: Windows 10+ / macOS 10.15+ / Linux (Ubuntu 18.04+)

### 可选工具
- **tree**: 用于显示目录结构（脚本会自动安装）
- **代理工具**: 如果需要访问外网（如Clash，监听7890端口）

## ⚡ 一键安装脚本

### 脚本功能概览
Claude Code安装脚本提供以下功能：
- 🌳 自动安装系统工具（tree命令）
- 📦 全局安装Claude Code
- 📁 配置自定义Commands（支持软链接模式）
- 📁 配置Agents（支持软链接模式）
- 📁 配置Skills（复制模式，自动安装依赖）
- 🔗 配置Opencode兼容性
- 🔧 自动配置代理和网络设置

### 安装方式

#### Linux/macOS系统
```bash
# 完整安装（推荐）
./setup_claude_code.sh

# 仅同步配置（跳过npm包安装）
./setup_claude_code.sh --sync-only

# 强制使用复制模式（不使用软链接）
./setup_claude_code.sh --copy
```

#### Windows系统

**重要提示**: Windows用户建议使用WSL2（Windows Subsystem for Linux 2）来获得最佳体验。

**PowerShell（WSL2引导模式）:**
```powershell
# 该脚本将检测WSL2环境，如果未安装会自动引导安装
.\setup_claude_code.ps1
```

该脚本会：
1. 检测WSL2是否已安装
2. 如果未安装，自动安装WSL2和Ubuntu
3. 引导在WSL2中运行Linux安装脚本

**在WSL2中执行（推荐）:**
```bash
# 在WSL2中切换到项目目录
cd /mnt/c/path/to/ai-code-review

# 执行Linux安装脚本
./setup_claude_code_linux.sh
```

### 安装过程详解

脚本执行时会按以下步骤进行：

1. **参数解析**
   - 解析 `--sync-only`（仅同步配置）
   - 解析 `--copy`（使用复制模式而非软链接）

2. **环境检测**
   - 检查npm是否安装
   - 检测操作系统类型
   - 检测代理工具（端口7890）

3. **系统工具安装**（完整模式）
   - 自动安装tree命令（Windows使用winget/chocolatey，macOS使用brew，Linux使用apt/yum）

4. **Claude Code相关安装**（完整模式）
   - 检测Claude Code版本（2.1.x可跳过重装）
   - 卸载旧版本（如果存在）
   - 安装最新版Claude Code (`@anthropic-ai/claude-code`)
   - 使用淘宝镜像源加速下载

5. **配置文件复制/链接**
   - **Commands**: 默认使用软链接模式，配置到 `~/.claude/commands/`
   - **Agents**: 默认使用软链接模式，配置到 `~/.claude/agents/`
   - **Skills**: 使用复制模式，复制到 `~/.claude/skills/`
   - **Opencode兼容**: 创建软链接到 `~/.config/opencode/`

6. **依赖安装**
   - 自动安装Skills所需的npm依赖
   - 先安装父目录公共依赖（如feishu-token-manager.js需要的axios）
   - 再逐个安装各子skill的依赖
   - 配置npm注册表镜像源

## ⚙️ 安装后配置

### 1. 启动Claude Code

直接运行：

```bash
claude
```

### 2. 验证安装

```bash
# 检查Claude Code版本
claude --version

# 测试命令可用性
claude --help
```

## 🎯 自定义Commands详解

团队提供了一系列实用的自定义Commands，全部位于`xm`命名空间下，共**23个命令**。

### 1. 需求与设计阶段（4个命令）

| Command | 功能描述 | 使用示例 |
|---------|----------|----------|
| `/xm:prd-analyze` | 分析PRD文档质量，发现矛盾、遗漏和不明确之处 | `/xm:prd-analyze` |
| `/xm:prd-to-context` | 将PRD文档转换为Claude Code项目上下文文档（CLAUDE.md） | `/xm:prd-to-context` |
| `/xm:new-feature` | 快速开发新功能，包括方案设计、任务分解、测试验证 | `/xm:new-feature` |
| `/xm:spec-driven-dev` | 规格驱动开发流程，自动配置spec-workflow MCP | `/xm:spec-driven-dev` |

### 2. 代码生成与架构（3个命令）

| Command | 功能描述 | 使用示例 |
|---------|----------|----------|
| `/xm:ddl-to-service` | 根据DDL建表语句自动生成Spring Boot服务全栈代码（DDD架构） | `/xm:ddl-to-service` |
| `/xm:create-command` | 快速创建自定义Claude命令，生成规范的/命令 | `/xm:create-command` |
| `/xm:init-tech-docs` | 读取技术方案文档，创建分支、生成TODO清单 | `/xm:init-tech-docs` |

### 3. 开发与测试（8个命令）

| Command | 功能描述 | 使用示例 |
|---------|----------|----------|
| `/xm:junit-java` | 给定类名，生成高质量JUnit5单元测试用例 | `/xm:junit-java UserService` |
| `/xm:junit-clover` | 智能生成JUnit5单元测试，支持类名或飞书文档输入，生成覆盖率报告 | `/xm:junit-clover` |
| `/xm:junit5-migration` | 快速迁移Java Spring Boot项目从JUnit4到JUnit5 | `/xm:junit5-migration` |
| `/xm:bugfix` | 快速修复bug，支持日志分析、代码定位、修复验证 | `/xm:bugfix` |
| `/xm:bugfix-yunxiao` | 自动修复云效测试环境bug，支持TraceID和cURL调试 | `/xm:bugfix-yunxiao` |
| `/xm:create-branch` | 拉取最新master并根据需求描述创建符合规范的新分支 | `/xm:create-branch` |
| `/xm:javadoc-and-commit` | 自动为当前分支新增的Java文件生成Javadoc注释并提交 | `/xm:javadoc-and-commit` |
| `/xm:review-fix` | 修复代码评审(Code Review)发现的问题 | `/xm:review-fix` |

### 4. 代码分析与优化（4个命令）

| Command | 功能描述 | 使用示例 |
|---------|----------|----------|
| `/xm:analyze-code-logic` | 分析Java方法的核心逻辑，关注Dubbo调用和SQL，生成飞书文档 | `/xm:analyze-code-logic` |
| `/xm:trace-frontend-logic` | 追踪前端业务逻辑判断条件，分析关键字段来源，输出后端接口映射表 | `/xm:trace-frontend-logic` |
| `/xm:log-enhancer` | 智能日志增强，为Java代码自动添加合理的日志语句 | `/xm:log-enhancer` |
| `/xm:cr-universal` | 对多语言代码变更进行生产级代码审查，支持批量MR评审或本地分支评审 | `/xm:cr-universal` |

### 5. 工具与配置（2个命令）

| Command | 功能描述 | 使用示例 |
|---------|----------|----------|
| `/xm:setup-skills` | 自动配置Skills权限到~/.claude/settings.local.json | `/xm:setup-skills` |
| `/xm:gitcommit` | 编写git commit消息并推送到远程仓库 | `/xm:gitcommit` |

### 6. 云效任务（1个命令）

| Command | 功能描述 | 使用示例 |
|---------|----------|----------|
| `/xm:yunxiao-task-generate` | 快捷从云效需求排期创建子任务，支持多负责人任务自动拆分 | `/xm:yunxiao-task-generate` |

### 7. 项目配置（1个命令）

| Command | 功能描述 | 使用示例 |
|---------|----------|----------|
| `/xm:setup-java` | 快速设置Java项目配置 | `/xm:setup-java` |

**命令文件位置**: `~/.claude/commands/xm/`（软链接指向仓库源文件）

## 🔧 Skills功能详解

Skills是Claude Code的扩展功能，提供专业的领域能力。共**14个技能**。

### 1. 文档管理类（2个）

#### `feishu-doc-read` - 飞书文档读取
**功能**: 读取任意飞书文档内容并转为Markdown格式

**特性**:
- 📄 支持多种文档格式（wiki/doc/docx）
- 🔄 智能模式识别（查看内容 vs 导出文件）
- 📂 自动依赖管理

**使用方式**:
```bash
# 只查看内容（--no-save参数）
读取飞书文档内容 https://summerfarm.feishu.cn/wiki/xxx

# 导出为文件
导出飞书文档为Markdown https://summerfarm.feishu.cn/wiki/xxx
```

#### `feishu-doc-write` - 飞书文档创建
**功能**: 自动撰写内容并创建飞书在线文档

**使用方式**:
```bash
请创建飞书文档，标题为"项目技术方案"，内容包括...
```

### 2. 可视化类（1个）

#### `draw-mermaid-diagram` - Mermaid图表生成
**功能**: 生成精确的Mermaid图表代码，支持21种图表类型

**支持的图表类型**:
- 📊 流程图（Flowchart）、时序图（Sequence）、类图（Class）
- 📈 ER图、状态图（State）、甘特图（Gantt）
- 🗺️ 思维导图、用户旅程图、Git图等

**核心流程**: 需求分析 → 图表选择 → 语法文档阅读 → 代码生成 → 自动校验（最多3次重试）

**使用方式**:
```bash
请绘制一个用户登录流程的Mermaid流程图
```

### 3. 云效集成类（5个）

#### `generate-workitem` - 云效工作项批量创建
**功能**: AI辅助解析排期并批量创建子工作项

**输入格式**: JSON格式的任务列表
```json
[
  {
    "taskName": "任务名称",
    "assignee": "负责人",
    "startDate": "2026-01-20",
    "endDate": "2026-01-25"
  }
]
```

#### `get-workitem-detail` - 云效工作项详情查询
**功能**: 获取工作项详情（标题、描述、状态、负责人、TraceID等）

**支持**: 所有类型工作项（Bug、需求、任务）

#### `list-mr-details` - 云效MR详情查询
**功能**: 获取合并请求的详细信息（源分支、目标分支、状态、最新版本、最新评论）

**支持**: 单个或批量查询（逗号分隔）

**集成**: 可配合 `code-reviewer-java` subagent 进行代码评审

#### `post-mr-comments` - MR评论发表
**功能**: 向云效MR自动发表代码审查评论

**支持**: 行内评论（INLINE_COMMENT）、全局评论（GLOBAL_COMMENT）

**推荐方式**: 使用 `--file` 参数避免命令行长度限制

#### `post-workitem-comment` - 工作项评论发表
**功能**: 向云效工作项发表评论，支持Markdown格式

### 4. Java开发类（4个）

#### `java-class-comment` - Java类注释生成
**功能**: 自动为新建Java类生成标准Javadoc注释

**包含字段**:
- @Author（从git user.name获取）
- @Date（YYYY/MM/DD HH:mm格式）
- @Version（1.0）

#### `junit5-migrator` - JUnit4到JUnit5迁移
**功能**: 自动化JUnit4到JUnit5迁移

**完整流程**:
1. 备份pom.xml
2. 移除JUnit4，添加JUnit5依赖（确保junit-jupiter-engine存在）
3. 批量替换注解和导入语句
4. 运行测试验证

#### `mvn-tester` - Maven测试执行
**功能**: 运行Maven单元测试或集成测试

**自动检测**: 通过查找 `*Application.java` 自动判断starter模块

**参数**:
- `-p/--profile`（Spring配置环境）
- `-g/--group`（Dubbo provider group）

#### `openclover` - 代码覆盖率测试
**功能**: 使用OpenClover运行覆盖率测试（仅支持纯单元测试）

**重要限制**: 不支持 `@SpringBootTest` 集成测试

**特点**:
- 自动检测多模块项目，生成聚合报告
- 自动检测集成测试并拒绝运行
- 彩色表格展示结果+JSON数据

**覆盖率目标**: 行80%、分支70%、方法90%

### 5. 基础工具类（2个）

#### `mysql-executor` - MySQL查询执行
**功能**: 安全执行MySQL数据库查询

**允许**: SELECT（直接执行）、INSERT/UPDATE（需二次确认）

**禁止**: DELETE、DROP、TRUNCATE、ALTER TABLE等高危操作

#### `sls-log` - SLS日志查询
**功能**: 根据TraceID查询阿里云SLS日志

**自动拼接**: logstore名称 `prod-{app_name}-stdout-log`

**参数**:
- `--hours`（查询时间范围，默认24小时）
- `--limit`（最大行数，默认50）

**输出**: Markdown表格+自动保存CSV文件

**技能文件位置**: `~/.claude/skills/`（复制模式，含依赖安装）

## 🤖 Agents代理详解

Agents是高级代码评审专家，共**4个代理**，形成双层质量把关体系。

### 架构设计

```
┌─────────────────────────────────────────────┐
│         语言专家层（第一层评审）              │
├─────────────────────────────────────────────┤
│  code-reviewer-java.md          (Java)      │
│  code-reviewer-javascript.md    (JS/Vue)    │
│  code-reviewer-python.md        (Python)    │
└──────────────┬──────────────────────────────┘
               │ 生成评审报告
               ▼
┌─────────────────────────────────────────────┐
│      质量守门人层（第二层把关）               │
├─────────────────────────────────────────────┤
│  cr-report-critic.md                        │
│  （批判性审查报告，过滤臆测性问题）           │
└─────────────────────────────────────────────┘
```

### 1. code-reviewer-java - Java代码评审代理

**核心功能**: 对云效MR进行深度Java代码评审，输出结构化评审报告

**关键特性**:
- **核心原则**: 基于事实，拒绝臆测。禁止建议性改进和假设性推断
- **工作流程**:
  1. 获取代码差异（git diff 通过远程分支引用）
  2. 识别核心入口类（Service、Controller、Provider、Repository等）
  3. 顺藤摸瓜式深度分析，追踪调用链路

**评审优先级**:
- 🔴 最高：Service/Controller/DubboProvider
- 🟠 高：Facade/DomainService
- 🟡 中：Repository/Entity
- 🟢 低：Config/Util

**严重性等级（4级）**:
- 🔴 **阻断级**：致命错误（逻辑错误、NPE、内存泄漏、安全漏洞、死循环）
- 🟠 **严重级**：工程规范问题（重复代码、异常处理不当、性能隐患）
- 🟡 **次要级**：可维护性建议（命名、过长函数、注释缺失）
- 🟢 **提示级**：代码风格问题（拼写、格式、风格偏好）

**10大评审标准**: 正确性、安全性、效率、可维护性、测试、性能、可扩展性、模块化、错误日志、关联影响

### 2. code-reviewer-javascript - JavaScript/Vue.js代码评审代理

**核心功能**: 对云效MR进行深度JavaScript/Vue代码评审

**支持生态**: Vue 3、Vue 2、Vue Router、Pinia、Vuex、uni-app、mpvue、TypeScript

**核心分析策略**: 状态/API层 → 组合式函数 → UI组件 → 模板和交互

**重点关注**:
- 响应式丢失（Reactivity Loss）
- 内存泄漏（未移除事件监听）
- 类型安全

**严重性等级（4级）**:
- 🔴 **阻断级**：状态管理死循环、内存泄漏、渲染崩溃、XSS漏洞、路由权限缺陷
- 🟠 **严重级**：渲染性能问题、资源加载未优化、包体积增长、主线程阻塞
- 🟡 **次要级**：组件设计耦合、代码组织混乱、TS类型不严谨、表单逻辑缺陷
- 🟢 **提示级**：CSS命名、代码格式化、拼写错误、语法简写建议

**9大评审标准**: 功能正确性、Vue响应式、组件设计、状态管理、性能优化、代码规范、安全性、可维护性、错误处理

### 3. code-reviewer-python - Python代码评审代理

**核心功能**: 对云效MR进行深度Python代码评审

**支持框架**: FastAPI、Django、Flask

**核心分析策略**: API/Route入口 → 业务逻辑层 → 数据模型/工具层

**文件优先级**:
- 🔴 最高：API/Route、Service/Logic
- 🟠 高：DataModel、Dependency/Config
- 🟡 中：Utility、Task/Worker
- 🟢 低：Tests

**严重性等级（4级）**:
- 🔴 **阻断级**：语法错误、ImportError、KeyError/NPE风险、SQL注入、资源泄漏、异步错误
- 🟠 **严重级**：重复代码、类型提示错误、同步代码阻塞异步、N+1查询、可变默认参数、硬编码凭证
- 🟡 **次要级**：PEP 8规范违反、函数过长、docstring缺失、调试打印遗留
- 🟢 **提示级**：导入排序、代码格式化、拼写错误

**10大评审标准**: 正确性、Pythonic、类型安全、异步正确性、异常处理、安全性、效率、可维护性、测试、框架规范

### 4. cr-report-critic - CR报告批判性审查代理

**核心功能**: 批判性审查其他Agent出具的代码评审报告，过滤臆测性问题，仅保留真正成立的issue

**哲学原则**: **怀疑主义优先** - 每个问题默认为"有罪推定"（假设是臆测的），直到用代码证据证明它成立

**工作流程**:
1. 读取CR报告
2. 准备验证环境（git fetch，获取远程分支代码）
3. 逐一验证每个问题：
   - NPE问题：追溯变量来源是否真的可能为null
   - 逻辑错误：验证是否真的是错误
   - 性能问题：确认是否在热点代码中、对象是否可复用
   - 安全问题：能否构造实际攻击payload
   - DRY违反：重复代码是否超过10行
   - POLA/SRP违反：是否真的违反原则且有实际危害
4. 记录验证结果，直接更新原报告文件
5. 更新统计数据和有效率指标

**应剔除的问题类型**:
- 臆测性问题（使用"可能"、"也许"等不确定措辞）
- 假设性风险（"高并发可能有问题"）
- 建议性改进（"建议增加"、"最好能"）
- 风格争论（命名、代码格式）
- 过度防御（已有框架保护仍要求检查）
- 理论性问题（引用设计模式但无实际影响）
- 重复计数（同一问题被拆分计数）

**三问检验法**（必须全部通过）:
1. **证据是否充分？**（必须定位到具体位置、能复现、调用链完整）
2. **影响是否真实？**（必须是具体后果、确定发生、考虑框架保护）
3. **是否值得修复？**（修复收益大于成本、是客观问题、影响实际运行）

**代理文件位置**: `~/.claude/agents/`（软链接指向仓库源文件）

## 🚀 快速启动命令

### cc-xm 快速启动别名

为了快速启动使用内部镜像服务的Claude Code，可以配置以下别名：

#### 方法1：临时使用（当前会话有效）

```bash
export ANTHROPIC_BASE_URL=http://jishubudemac-mini.local:8317 \
       ANTHROPIC_AUTH_TOKEN=jishubu \
       ANTHROPIC_DEFAULT_OPUS_MODEL=mirror/claude-opus-4-5-20251101 \
       ANTHROPIC_DEFAULT_SONNET_MODEL=mirror/claude-sonnet-4-5-20250929 \
       ANTHROPIC_DEFAULT_HAIKU_MODEL=xm/glm && \
claude --model opus
```

#### 方法2：配置永久别名（推荐）

在你的shell配置文件中添加别名：

**对于Bash用户（编辑 ~/.bashrc）:**
```bash
echo 'alias cc-xm="export ANTHROPIC_BASE_URL=http://jishubudemac-mini.local:8317 ANTHROPIC_AUTH_TOKEN=jishubu ANTHROPIC_DEFAULT_OPUS_MODEL=mirror/claude-opus-4-5-20251101 ANTHROPIC_DEFAULT_SONNET_MODEL=mirror/claude-sonnet-4-5-20250929 ANTHROPIC_DEFAULT_HAIKU_MODEL=xm/glm && claude --model opus"' >> ~/.bashrc
source ~/.bashrc
```

**对于Zsh用户（编辑 ~/.zshrc）:**
```bash
echo 'alias cc-xm="export ANTHROPIC_BASE_URL=http://jishubudemac-mini.local:8317 ANTHROPIC_AUTH_TOKEN=jishubu ANTHROPIC_DEFAULT_OPUS_MODEL=mirror/claude-opus-4-5-20251101 ANTHROPIC_DEFAULT_SONNET_MODEL=mirror/claude-sonnet-4-5-20250929 ANTHROPIC_DEFAULT_HAIKU_MODEL=xm/glm && claude --model opus"' >> ~/.zshrc
source ~/.zshrc
```

#### 使用方式

配置完成后，直接运行：
```bash
cc-xm
```

即可快速启动使用内部镜像的Claude Code（Opus 4.5模型）。

#### 环境变量说明

| 环境变量 | 值 | 说明 |
|---------|---|------|
| `ANTHROPIC_BASE_URL` | `http://jishubudemac-mini.local:8317` | 内部镜像服务地址 |
| `ANTHROPIC_AUTH_TOKEN` | `jishubu` | 内部认证令牌 |
| `ANTHROPIC_DEFAULT_OPUS_MODEL` | `mirror/claude-opus-4-5-20251101` | Opus 4.5 镜像模型 |
| `ANTHROPIC_DEFAULT_SONNET_MODEL` | `mirror/claude-sonnet-4-5-20250929` | Sonnet 4.5 镜像模型 |
| `ANTHROPIC_DEFAULT_HAIKU_MODEL` | `xm/glm` | Haiku替代模型（使用GLM） |

## 🔗 环境变量配置

### 飞书相关
```bash
# 飞书应用配置（用于文档读写）
export WIKI_FEISHU_APP_ID="your_app_id"
export WIKI_FEISHU_APP_SECRET="your_app_secret"
```

### 云效相关
```bash
# 云效访问令牌（用于MR评论）
export YUNXIAO_TOKEN="your_yunxiao_token"
```

### LLM配置
```bash
# LLM API配置（用于部分Skills）
export XM_LLM_API_KEY="your_api_key"
export XM_LLM_BASE_URL="https://api.example.com/v1"
export XM_LLM_MODEL="deepseek-v3"
```

### 代理配置
```bash
# HTTP代理（可选）
export HTTP_PROXY="http://127.0.0.1:7890"
export HTTPS_PROXY="http://127.0.0.1:7890"
```

## 🚨 常见问题

### Q1: 安装过程中npm安装失败
**解决方案**:
```bash
# 清理npm缓存
npm cache clean --force

# 使用淘宝镜像
npm config set registry https://registry.npmmirror.com

# 重新运行安装脚本
./setup_claude_code.sh --sync-only
```

### Q2: Commands或Skills不可用
**解决方案**:
```bash
# 重新同步配置
./setup_claude_code.sh --sync-only

# 检查文件权限
ls -la ~/.claude/commands/
ls -la ~/.claude/skills/
```

### Q4: 飞书文档相关功能报错
**解决方案**:
```bash
# 检查环境变量
echo $WIKI_FEISHU_APP_ID
echo $WIKI_FEISHU_APP_SECRET

# 重新配置feishu-doc-read skill
cd ~/.claude/skills/feishu-doc-read
npm install
```

### Q5: 代码审查报错"不是Git仓库"
**解决方案**:
```bash
# 确保在Git项目目录中
cd /path/to/your/git/project
git status

# 初始化Git仓库（如果需要）
git init
git add .
git commit -m "Initial commit"
```

### Q6: Windows用户安装失败
**解决方案**:
```powershell
# 推荐使用WSL2
# 1. 以管理员身份运行PowerShell
.\setup_claude_code.ps1

# 2. 脚本会自动引导安装WSL2
# 3. 安装完成后在WSL2中运行
cd /mnt/c/path/to/ai-code-review
./setup_claude_code_linux.sh
```

### Q7: 软链接模式下文件修改不生效
**解决方案**:
```bash
# 软链接模式下，修改仓库源文件即可立即生效
# 如果需要使用复制模式，重新运行安装脚本：
./setup_claude_code.sh --copy
```

### Q8: Skills依赖安装失败
**解决方案**:
```bash
# 手动重新安装依赖
cd ~/.claude/skills

# 先安装父目录公共依赖
npm install --production --registry=https://registry.npmmirror.com

# 再逐个安装子skill依赖
for dir in */; do
  if [ -f "$dir/package.json" ]; then
    cd "$dir"
    npm install --production --registry=https://registry.npmmirror.com
    cd ..
  fi
done
```

## 🔄 更新与维护

### 更新Commands和Skills
```bash
# 拉取最新代码
git pull origin main

# 重新同步配置（Commands会自动生效，Skills需要重新复制）
./setup_claude_code.sh --sync-only
```

### 更新Claude Code版本
```bash
# 完整重装（推荐）
./setup_claude_code.sh

# 或手动更新
npm update -g @anthropic-ai/claude-code
```

### 切换软链接/复制模式
```bash
# 从复制模式切换到软链接模式
./setup_claude_code.sh --sync-only

# 从软链接模式切换到复制模式
./setup_claude_code.sh --sync-only --copy
```

### 备份配置
```bash
# 备份个人配置
cp -r ~/.claude ~/.claude.backup.$(date +%Y%m%d)
```

### 清理旧版本
```bash
# 清理npm缓存
npm cache clean --force

# 清理旧的软链接
find ~/.claude/commands -type l -delete
find ~/.claude/agents -type l -delete

# 重新安装
./setup_claude_code.sh
```

## 📊 完整工作流示例

以下是使用Claude Code的完整开发流程示例：

```bash
# 1. 分析PRD文档
claude
> /xm:prd-analyze

# 2. 转换为项目上下文
> /xm:prd-to-context

# 3. 创建功能分支
> /xm:create-branch

# 4. 生成服务代码（如果有DDL）
> /xm:ddl-to-service

# 5. 开发新功能
> /xm:new-feature

# 6. 生成单元测试并检查覆盖率
> /xm:junit-clover UserService

# 7. 分析代码逻辑（生成文档）
> /xm:analyze-code-logic

# 8. 添加Javadoc并提交
> /xm:javadoc-and-commit

# 9. 代码审查
> /xm:cr-universal

# 10. 修复审查问题
> /xm:review-fix

# 11. 最终提交
> /xm:gitcommit
```

## 📞 技术支持

如果在安装或使用过程中遇到问题，可以通过以下方式获取帮助：

1. **查看日志**: 检查安装过程中的错误信息
2. **GitHub Issues**: 在项目仓库提交Issue
3. **团队联系**: 联系技术团队
4. **文档查看**:
   - Commands开发指南: `Claude-Code-Commands开发指南.md`
   - Skills开发指南: `Claude-Code-Skills-开发指南.md`
   - Agents架构: `AGENTS.md`

## 📂 目录结构总览

```
ai-code-review/
├── claude/
│   ├── commands/xm/           # 23个自定义命令
│   ├── agents/                # 4个代码评审代理
│   ├── skills/                # 14个技能
│   └── settings.json          # Claude配置
├── setup_claude_code.sh       # Linux/macOS安装脚本
├── setup_claude_code_linux.sh # Linux专用脚本
├── setup_claude_code.ps1      # Windows安装脚本（WSL2引导）
├── CLAUDE.md                  # 项目说明（deprecated目录已废弃）
└── 一键配置Claude Code_2026-01.md  # 本文档
```

## 🎉 结语

通过本配置指南，您应该已经成功安装了团队的Claude Code环境。这套工具集合包含了：

- **23个Commands**：覆盖从需求分析到代码交付的完整工作流
- **14个Skills**：提供文档管理、可视化、云效集成、Java开发、基础工具等专业能力
- **4个Agents**：形成双层质量把关体系，确保代码评审的高质量

**核心优势**:
- ✅ 软链接模式：Commands和Agents修改立即生效
- ✅ 多平台支持：Claude Code、Opencode
- ✅ 自动化程度高：依赖自动安装、代理自动检测、端口自动验证
- ✅ 生产级质量：代码评审基于事实、拒绝臆测、双层把关

记得定期更新工具和配置，以享受最新功能和安全改进。

---

**文档版本**: 2026-01
**最后更新**: 2026年1月28日
**维护团队**: 技术团队
