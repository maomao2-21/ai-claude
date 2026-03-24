---
name: find-skills
description: 根据用户描述的需求，搜索并推荐匹配的 Claude Code Skill，用于发现和安装社区技能
allowed-tools: [Bash, Read]
---

# Find Skills - 技能发现工具

## 功能描述

此 Skill 帮助用户**根据大概的想法或需求，快速搜索并发现匹配的 Claude Code Skill**：

- 分析用户意图，提取关键词进行搜索
- 通过 `npx skills find` 命令在社区技能库（[skills.sh](https://skills.sh/)）中查询
- 列出匹配的 Skill 并提供安装命令

## 安装机制

脚本会通过 `pwd` 向上查找是否存在 `setup_claude_code.sh` 来判断当前所在工程：

| 场景 | 安装方式 |
| ---- | -------- |
| **在本工程目录内**（`ai-code-review`）| 下载到工程 `claude/skills/`，再执行 `setup_claude_code.sh --sync-only` 同步 |
| **不在本工程目录内** | 直接 `npx skills add -g` 全局安装到用户目录 |

## 何时触发该 Skill

当用户出现以下表达时，优先使用此 Skill：

- **"有没有做 X 的技能？"** / **"帮我找个 X 的 Skill"**
- **"怎么做 X？"**（X 听起来像一个可复用的专业能力）
- **"你能帮我做 X 吗？"**（X 是超出通用能力的专业领域）
- **"我想扩展 AI 的能力"** / **"有没有现成的工具"**
- 用户提到某个领域并希望自动化（部署、测试、文档、设计等）

## 使用方式

### 搜索技能

```bash
bash ~/.claude/skills/find-skills/run.sh "<搜索关键词>"
```

### 安装技能

```bash
bash ~/.claude/skills/find-skills/run.sh --install "<owner/repo@skill-name>"
```

### 列出已安装技能

```bash
bash ~/.claude/skills/find-skills/run.sh --list
```

## 参数说明

| 参数              | 必填 | 说明                                          |
| ----------------- | ---- | --------------------------------------------- |
| `<关键词>`        | 是   | 搜索关键词，支持多词，如 `react performance`  |
| `--install <pkg>` | 否   | 安装指定 Skill（自动选择工程模式或全局模式）  |
| `--list`          | 否   | 列出 `~/.claude/skills/` 下已安装的所有 Skill |

## 工作流程

### Step 1：理解需求

从用户描述中识别：
1. **领域**（如：React、测试、部署、飞书、Git）
2. **具体任务**（如：性能优化、自动提交、文档同步）
3. **关键词**（提炼 1-3 个英文搜索词）

### Step 2：执行搜索

```bash
bash ~/.claude/skills/find-skills/run.sh "<关键词>"
```

搜索示例：

| 用户意图 | 搜索关键词 |
| -------- | ---------- |
| "帮我优化 React 性能" | `react performance` |
| "自动生成 PR 描述" | `pr review` |
| "自动生成 CHANGELOG" | `changelog` |
| "飞书消息通知" | `feishu notification` |

### Step 3：展示结果并询问是否安装

找到匹配技能后，向用户展示 Skill 名称、功能、安装命令，并询问是否安装。

示例回复：
```
找到了一个匹配的 Skill！✨

vercel-react-best-practices
React 和 Next.js 性能优化指南（来自 Vercel Engineering）

安装命令：
bash ~/.claude/skills/find-skills/run.sh --install vercel-labs/agent-skills@vercel-react-best-practices

了解更多：https://skills.sh/vercel-labs/agent-skills/vercel-react-best-practices
```

### Step 4：执行安装

用户确认后执行：

```bash
bash ~/.claude/skills/find-skills/run.sh --install "<owner/repo@skill-name>"
```

脚本会自动判断安装方式（工程内 vs 全局），无需用户关心。

## 常见技能分类

| 分类        | 关键词示例                               |
| ----------- | ---------------------------------------- |
| Web 开发    | react, nextjs, typescript, css, tailwind |
| 测试        | testing, jest, playwright, e2e           |
| DevOps      | deploy, docker, kubernetes, ci-cd        |
| 文档        | docs, readme, changelog, api-docs        |
| 代码质量    | review, lint, refactor, best-practices   |
| 设计        | ui, ux, design-system, accessibility     |
| 效率工具    | workflow, automation, git                |

## 使用示例

### 示例 1：搜索并安装（在本工程内）

```
用户：有没有帮我做 Code Review 的技能？

执行步骤：
1. 搜索：bash ~/.claude/skills/find-skills/run.sh "code review pr"
2. 展示搜索结果，询问用户是否安装
3. 用户确认后：bash ~/.claude/skills/find-skills/run.sh --install "<pkg>"
4. 脚本检测到在 ai-code-review 工程内：
   - 下载到 claude/skills/<skill-name>/
   - 执行 setup_claude_code.sh --sync-only
   - 完成！
```

### 示例 2：在非工程目录直接安装

```
用户：（在其他项目目录）找个 React 性能优化的 Skill 装一下

执行步骤：
1. 搜索：bash ~/.claude/skills/find-skills/run.sh "react performance"
2. 用户确认后：bash ~/.claude/skills/find-skills/run.sh --install "<pkg>"
3. 脚本检测到不在本工程内：
   - 直接 npx skills add <pkg> -g 全局安装
   - 完成！
```

### 示例 3：未找到匹配结果时

```
用户：有没有做 XYZ 的技能？

执行步骤：
1. 搜索：bash ~/.claude/skills/find-skills/run.sh "xyz"
2. 未找到结果，回复：
   "暂时没有找到与 'XYZ' 相关的 Skill，我可以直接帮你完成这个任务！
   如果这是你经常做的事情，可以参考《Claude-Code-Skills-开发指南.md》自己开发一个。"
```

## 注意事项

1. **网络要求**：搜索和下载需要访问 npm 和 skills.sh，请确保网络畅通
2. **工程检测**：脚本通过 `pwd` 向上逐级查找 `setup_claude_code.sh` 来识别工程目录
3. **搜索词**：用英文关键词效果更好（社区以英文为主）
4. **生效时机**：安装后重新开始 Claude Code 会话即可使用新技能
5. **Windows 用户**：请在 WSL2（Ubuntu）环境下运行此脚本，安装方式与 Linux/macOS 完全一致；
   如尚未配置 WSL2，请先运行工程目录下的 `setup_claude_code.ps1` 完成 WSL2 初始化
