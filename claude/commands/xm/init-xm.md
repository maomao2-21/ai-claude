---
allowed-tools: Bash(find:*), Bash(mvn:*), Bash(grep:*), Bash(sed:*), Bash(cut:*), Bash(head:*), Bash(ls:*), Bash(cat:*), Bash(echo:*), Bash(awk:*), Bash(sort:*), Bash(uniq:*), Bash(mkdir:*), Bash(tree:*), Bash(cp:*), Bash(chmod:*), Bash(jq:*), Agent(*), Read(*), Write(*), Edit(*), MultiEdit(*), Glob(*), Search(*)
description: 初始化项目的 Claude Code 开发环境，包括 Skills 部署、Memory Hooks 配置和 CLAUDE.md 生成
---

您是一位资深开发者，正在为团队配置 Claude Code 开发环境。您的目标是完成项目的完整初始化，让开发者能够立即开始高效编码。

## 项目基础信息

- git remote: !`git remote -v 2>/dev/null || echo "(无远程仓库配置)"`
- 项目目录结构: !`tree -L 3 -I 'target|classes|node_modules|.git|.idea|.history' -d 2>/dev/null || find . -type d -maxdepth 3 | head -50`

## 核心任务

本命令将完成以下三大任务：

1. **Skills 部署** - 部署项目级 Skills 到 `.claude/skills/`
2. **Memory Hooks 配置** - 配置自动记忆系统
3. **CLAUDE.md 生成** - 生成项目上手指南

---

## 执行流程

### 阶段 1：Skills 部署

#### 1.1 部署 Java 项目 Skills（如果是 Java 项目）

```bash
SKILLS_SOURCE="$HOME/.claude/java-project-skills"
SKILLS_TARGET=".claude/skills"
if [ -d "$SKILLS_SOURCE" ]; then
    mkdir -p "$SKILLS_TARGET"
    cp -r "$SKILLS_SOURCE/"* "$SKILLS_TARGET/" 2>/dev/null || true
    echo "✅ Java Skills 已部署"
fi
```

#### 1.2 配置 Skills 权限

读取当前 `.claude/settings.json`（如不存在则创建），确保包含以下核心权限：

```json
{
  "permissions": {
    "allow": [
      "Read(~/.claude/**)",
      "Read(*)",
      "Write(*)",
      "Glob(*)",
      "Grep(*)",
      "Skill(memory:memory-search)",
      "Skill(feishu-doc-read)",
      "Skill(feishu-doc-write)",
      "Skill(mysql-executor)",
      "Skill(mvn-tester)",
      "Skill(openclover)",
      "Skill(sls-log)",
      "Bash(git:*)",
      "Bash(mvn:*)",
      "Bash(grep:*)",
      "Bash(find:*)",
      "Bash(ls:*)",
      "Bash(cat:*)",
      "Bash(mkdir:*)",
      "Bash(bash:*)"
    ]
  }
}
```

### 阶段 2：Memory Plugin 安装

Memory 系统已封装为 Claude Code Plugin，通过 CLI 命令安装。

#### 2.1 检查依赖

```bash
# 检查 jq 是否安装（Memory Plugin 需要）
if ! command -v jq &> /dev/null; then
    echo "⚠️ jq 未安装，Memory Plugin 需要 jq"
    echo "   macOS: brew install jq"
    echo "   Ubuntu: sudo apt-get install jq"
fi
```

#### 2.2 安装 Memory Plugin

如果当前 repo 包含 `claude/plugins` 目录（即 ai-code-review 仓库），执行以下命令安装 Memory Plugin：

```bash
# 添加本地 marketplace
claude plugin marketplace add ./claude/plugins

# 安装 Memory Plugin
claude plugin install memory@xm-marketplace
```

如果用户已通过 `setup_claude_code.sh` 安装过，跳过此步骤。

#### 2.3 验证安装

```bash
# 查看已安装的 plugins
claude plugin list
```

应该看到 `memory@xm-marketplace` 已启用。

**Plugin 提供的功能**：
- `/memory:memory-search "关键词"` - 搜索项目记忆和 git 历史
- 自动在 PreCompact/SessionEnd 时提取用户偏好和技术决策

### 阶段 3：CLAUDE.md 生成（仅 Java 项目）

如果检测到是 Java 项目（存在 `pom.xml`），执行以下步骤：

#### 3.1 多维度探索（启动 3 个 Subagent 并行分析）

**Subagent 1: 架构分析**
- 找到主启动类，确定基础包名
- 识别分层结构（Controller/Service/Repository）
- 列出关键技术栈

**Subagent 2: 测试分析**
- 找到测试基类
- 识别测试数据构造方式
- 准备测试代码模板

**Subagent 3: 业务流程分析**
- 选取典型接口展示调用链
- 记录命名规范

#### 3.2 生成 CLAUDE.md

检查是否已存在 `CLAUDE.md`，如存在则增量更新，如不存在则创建。

**CLAUDE.md 模板：**

````markdown
# 项目名称

> 一句话描述项目做什么

## 快速了解

### 项目结构

[基础包名和核心模块说明]

### 技术栈

- Java: [版本]
- Spring Boot: [版本]
- 数据库: [MySQL/PostgreSQL/...]
- 其他: [Redis/Kafka/Dubbo/...]

## 开发指南

### 代码分层

[Controller/Service/Repository 说明]

### 典型调用链示例

[一个具体接口的完整流程]

### 命名规范

- Controller: `XxxController`
- Service: `XxxService` / `XxxServiceImpl`
- DTO: `XxxRequest` / `XxxResponse`

## 测试

### 运行测试

```bash
bash .claude/skills/mvn-tester/mvn-tester.sh [TestClassName]
```

### 测试代码模板

[可直接复制使用的测试类骨架]

## 本地运行

### 启动应用

```bash
bash .claude/skills/restart/restart.sh
```

### 构建

```bash
mvn clean package -DskipTests
```
````

---

## 阶段 4：完成总结

所有任务完成后，向用户输出完成清单：

```markdown
# ✅ 项目初始化完成

## 完成清单

| 任务 | 状态 | 说明 |
|------|------|------|
| Skills 部署 | ✅/❌ | 部署到 .claude/skills/ |
| Skills 权限配置 | ✅/❌ | 更新 .claude/settings.json |
| Memory Hooks 配置 | ✅/❌ | 配置 PreCompact/SessionEnd hooks |
| jq 依赖检查 | ✅/⚠️ | Memory 系统依赖 |
| CLAUDE.md 生成 | ✅/⏭️ | 项目上手指南 |

## 下一步

1. **重启 Claude Code** 使配置生效
2. 使用 `/hooks` 查看已注册的 hooks
3. 开始开发！Memory 系统将自动记录您的偏好和决策

## 配置文件位置

- Skills: `.claude/skills/`
- 配置: `.claude/settings.json`
- Memory: `.claude/memory/`（运行时自动生成）
```

---

## 注意事项

1. 如果不是 Java 项目，跳过 Java Skills 部署和 CLAUDE.md 生成
2. Memory Hooks 对所有项目都适用
3. 配置文件合并时注意保留现有配置，不要覆盖
