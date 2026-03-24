# Claude Code Skills 开发指南

> **构建丝滑的 AI 可调用能力模块**

本指南将帮助你快速开发高质量的 Claude Code Skills，重点介绍 **Bash 优先调用模式** 和 **自动依赖检测安装** 的最佳实践。

---

## 📋 目录

1. [Skill 是什么](#skill-是什么)
2. [Skill 目录结构](#skill-目录结构)
3. [核心文件详解](#核心文件详解)
4. [Bash 优先调用模式](#bash-优先调用模式)
5. [自动依赖检测安装](#自动依赖检测安装)
6. [SKILL.md 编写规范](#skillmd-编写规范)
7. [完整示例](#完整示例)
8. [最佳实践清单](#最佳实践清单)

---

## 🎯 Skill 是什么

Skill 是 Claude Code 的**可复用能力模块**，它让 AI 能够执行复杂的外部操作（如调用 API、处理文件、执行脚本）。

### Skill vs Command 的区别

| 特性         | Command (命令)           | Skill (技能)                 |
| ------------ | ------------------------ | ---------------------------- |
| **定位**     | 工作流程编排             | 原子能力封装                 |
| **调用方式** | 用户直接 `/xm:xxx`       | AI 自动识别并调用            |
| **实现方式** | Markdown 指令            | 脚本代码 (Bash/Node/Python)  |
| **典型场景** | 代码评审流程、项目初始化 | 飞书 API、Git 操作、文件处理 |

**核心理念**：

```
Command = 告诉 AI "做什么" (What)
Skill   = 告诉 AI "怎么做" (How)
```

---

## 📁 Skill 目录结构

每个 Skill 是 `~/.claude/skills/` 下的一个独立目录：

```
~/.claude/skills/
└── your-skill-name/
    ├── SKILL.md          # [必需] Skill 定义文件，AI 读取此文件理解如何调用
    ├── run.sh            # [推荐] Bash 入口脚本，处理依赖和参数
    ├── skill.js          # [可选] Node.js 实现（复杂逻辑）
    ├── skill.py          # [可选] Python 实现（数据处理）
    ├── package.json      # [可选] Node.js 依赖声明
    └── requirements.txt  # [可选] Python 依赖声明
```

### 文件优先级

| 优先级  | 入口文件     | 适用场景                           |
| ------- | ------------ | ---------------------------------- |
| 🥇 最高 | `run.sh`     | **推荐**：需要依赖管理、跨平台兼容 |
| 🥈 次高 | `skill.js`   | 复杂异步操作、API 调用             |
| 🥉 第三 | `skill.py`   | 数据处理、机器学习                 |
| ⬇️ 最低 | 纯 Bash 命令 | 极简操作，无外部依赖               |

---

## 📄 核心文件详解

### 1. SKILL.md - Skill 定义文件

这是 **AI 理解你 Skill 的唯一入口**，必须包含：

```markdown
---
name: your-skill-name
description: 一句话描述 Skill 功能
allowed-tools: [Read, Write, Bash]
---

# Skill 标题

## 功能描述

（描述核心能力）

## 使用方式

（提供 bash 调用命令）

## 参数说明

（参数表格）

## 使用示例

（具体场景示例）
```

### 2. run.sh - Bash 入口脚本

这是推荐的入口文件，负责：

- ✅ 检测运行环境（Node.js/Python）
- ✅ 自动安装依赖
- ✅ 参数校验和帮助信息
- ✅ 调用实际执行脚本

### 3. package.json / requirements.txt

声明依赖，让 `run.sh` 可以自动安装。

---

## 🔥 Bash 优先调用模式

### 为什么推荐 Bash 作为入口？

| 问题         | 直接调用 Node/Python             | Bash 包装后         |
| ------------ | -------------------------------- | ------------------- |
| **依赖缺失** | 报错：`Cannot find module 'xxx'` | ✅ 自动安装后重试   |
| **路径问题** | 相对路径混乱                     | ✅ 统一使用绝对路径 |
| **错误信息** | 堆栈信息冗长                     | ✅ 友好的中文提示   |
| **参数帮助** | 需要专门处理                     | ✅ 内置 usage 输出  |

### SKILL.md 中的调用方式

**❌ 不推荐**：直接调用脚本

```markdown
## 使用方式

node ~/.claude/skills/xxx/skill.js "参数"
```

**✅ 推荐**：通过 run.sh 调用

```markdown
## 使用方式

bash ~/.claude/skills/xxx/run.sh "参数"
```

### run.sh 标准模板

```bash
#!/bin/bash
# Skill 名称 - 入口脚本
# 功能：自动检测并安装依赖，然后执行主脚本
set -e

# ==================== 配置区 ====================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ==================== 环境检测 ====================
# 检查 Node.js（根据实际需求改为 python3）
if ! command -v node &> /dev/null; then
    echo "❌ 错误：未找到 Node.js，请先安装" >&2
    exit 1
fi

# ==================== 依赖安装 ====================
# 自动安装依赖（首次运行时）
if [ ! -d "$SCRIPT_DIR/node_modules" ]; then
    echo "📦 首次运行，正在安装依赖..." >&2
    cd "$SCRIPT_DIR"

    if ! npm install --silent 2>&1; then
        echo "❌ 依赖安装失败，请手动执行：cd $SCRIPT_DIR && npm install" >&2
        exit 1
    fi

    echo "✅ 依赖安装完成" >&2
fi

# ==================== 参数检查 ====================
if [ $# -lt 1 ]; then
    echo "用法: bash $0 [选项] <必填参数>" >&2
    echo "" >&2
    echo "选项:" >&2
    echo "  --option1    选项1说明" >&2
    echo "  --option2    选项2说明" >&2
    echo "" >&2
    echo "示例:" >&2
    echo "  bash $0 \"参数值\"" >&2
    exit 1
fi

# ==================== 执行脚本 ====================
node "$SCRIPT_DIR/skill.js" "$@"
```

### 关键设计点

1. **`set -e`**：任何命令失败立即退出，避免错误累积
2. **`SCRIPT_DIR`**：获取脚本所在目录，确保路径正确
3. **`>&2`**：日志输出到 stderr，不污染 stdout（结果输出）
4. **`"$@"`**：透传所有参数给实际脚本

---

## 📦 自动依赖检测安装

### Node.js 项目

**package.json 示例**：

```json
{
  "name": "your-skill-name",
  "version": "1.0.0",
  "description": "Skill 功能描述",
  "main": "skill.js",
  "dependencies": {
    "axios": "^1.6.0",
    "lodash": "^4.17.21"
  }
}
```

**run.sh 依赖检测逻辑**：

```bash
# 检测 node_modules 目录是否存在
if [ ! -d "$SCRIPT_DIR/node_modules" ]; then
    echo "📦 首次运行，正在安装依赖..." >&2
    cd "$SCRIPT_DIR"
    npm install --silent 2>&1
    echo "✅ 依赖安装完成" >&2
fi
```

### Python 项目

**requirements.txt 示例**：

```
requests>=2.28.0
pyyaml>=6.0
```

**run.sh 依赖检测逻辑**：

```bash
# 检查 Python 虚拟环境或已安装的包
VENV_DIR="$SCRIPT_DIR/.venv"

if [ ! -d "$VENV_DIR" ]; then
    echo "📦 首次运行，正在创建虚拟环境..." >&2
    python3 -m venv "$VENV_DIR"
    source "$VENV_DIR/bin/activate"
    pip install -r "$SCRIPT_DIR/requirements.txt" --quiet
    echo "✅ 依赖安装完成" >&2
else
    source "$VENV_DIR/bin/activate"
fi

python3 "$SCRIPT_DIR/skill.py" "$@"
```

### 依赖检测最佳实践

| 实践                   | 说明                                       |
| ---------------------- | ------------------------------------------ |
| **目录检测优于包检测** | 检查 `node_modules` 目录比检查单个包更高效 |
| **静默安装**           | 使用 `--silent` 或 `--quiet` 减少输出噪音  |
| **日志到 stderr**      | 安装日志输出到 `>&2`，不影响脚本返回值     |
| **失败回退提示**       | 自动安装失败时，给出手动安装命令           |

---

## 📝 SKILL.md 编写规范

### 必须包含的部分

```markdown
---
name: skill-name # Skill 唯一标识
description: 功能描述 # 一句话说明能力
allowed-tools: [Bash] # 允许的工具列表
---

# Skill 标题

## 功能描述

这个 Skill 的核心能力是...

## 使用方式

bash ~/.claude/skills/xxx/run.sh [参数]

## 参数说明

| 参数 | 必填 | 说明 |
| ---- | ---- | ---- |
| xxx  | 是   | xxx  |

## 使用示例

### 示例 1：场景描述

用户：...
执行：...
```

### 编写技巧

1. **使用方式要具体**：提供完整的 bash 命令，AI 可以直接复制执行
2. **参数用表格**：结构化信息更易理解
3. **示例要真实**：给出实际使用场景，帮助 AI 判断何时调用
4. **注意事项别漏**：首次使用自动安装、网络要求等

### 让 AI 更智能地选择模式

参考 `feishu-doc-read` 的模式选择指南：

```markdown
## 模式选择指南

| 用户意图关键词   | 使用模式         |
| ---------------- | ---------------- |
| 读取、查看、预览 | `--no-save`      |
| 导出、保存、下载 | 不加参数         |
| 意图不明确时     | 默认使用轻量模式 |
```

---

## 🎯 完整示例：创建一个新 Skill

以创建一个 "JSON 格式化" Skill 为例：

### 目录结构

```
~/.claude/skills/json-formatter/
├── SKILL.md
├── run.sh
├── skill.js
└── package.json
```

### SKILL.md

```markdown
---
name: json-formatter
description: 格式化 JSON 文件或字符串，支持压缩和美化
allowed-tools: [Bash, Read, Write]
---

# JSON 格式化工具

## 功能描述

此 Skill 可以格式化 JSON 数据，支持美化输出和压缩两种模式。

## 使用方式

**美化 JSON 文件**：
bash ~/.claude/skills/json-formatter/run.sh --pretty "文件路径"

**压缩 JSON 文件**：
bash ~/.claude/skills/json-formatter/run.sh --minify "文件路径"

## 参数说明

| 参数     | 必填 | 说明             |
| -------- | ---- | ---------------- |
| 文件路径 | 是   | JSON 文件路径    |
| --pretty | 否   | 美化输出（默认） |
| --minify | 否   | 压缩输出         |

## 使用示例

### 示例 1：美化 JSON

用户：帮我格式化这个 JSON 文件 ./data.json
执行：bash ~/.claude/skills/json-formatter/run.sh --pretty "./data.json"

## 注意事项

1. 首次使用自动安装依赖
2. 支持 UTF-8 编码
```

### run.sh

```bash
#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 环境检测
if ! command -v node &> /dev/null; then
    echo "❌ 错误：未找到 Node.js" >&2
    exit 1
fi

# 依赖安装
if [ ! -d "$SCRIPT_DIR/node_modules" ]; then
    echo "📦 首次运行，正在安装依赖..." >&2
    cd "$SCRIPT_DIR" && npm install --silent 2>&1
    echo "✅ 依赖安装完成" >&2
fi

# 参数检查
if [ $# -lt 1 ]; then
    echo "用法: bash $0 [--pretty|--minify] <JSON文件>" >&2
    exit 1
fi

node "$SCRIPT_DIR/skill.js" "$@"
```

### package.json

```json
{
  "name": "json-formatter",
  "version": "1.0.0",
  "main": "skill.js",
  "dependencies": {}
}
```

---

## ✅ 最佳实践清单

开发 Skill 时，请确保满足以下检查项：

### 文件结构

- [ ] 创建独立的 Skill 目录
- [ ] 包含 `SKILL.md` 定义文件
- [ ] 包含 `run.sh` 入口脚本
- [ ] 包含依赖声明文件（package.json / requirements.txt）

### run.sh 脚本

- [ ] 添加 `#!/bin/bash` 和 `set -e`
- [ ] 使用 `SCRIPT_DIR` 获取脚本目录
- [ ] 检测必要的运行环境（node/python3）
- [ ] 自动检测并安装依赖
- [ ] 提供参数帮助信息
- [ ] 日志输出到 stderr（`>&2`）
- [ ] 使用 `"$@"` 透传参数

### SKILL.md 文档

- [ ] 包含 frontmatter（name, description, allowed-tools）
- [ ] 提供完整的 bash 调用命令
- [ ] 参数使用表格说明
- [ ] 包含实际使用示例
- [ ] 说明注意事项和环境要求

### 用户体验

- [ ] 首次运行自动安装依赖
- [ ] 错误信息友好（中文 emoji 提示）
- [ ] 安装失败时给出手动修复命令
- [ ] 多模式时提供选择指南

---

## 📚 参考资料

- [feishu-doc-read](./claude/skills/feishu-doc-read/) - 飞书文档读取 Skill 示例
- [feishu-doc-write](./claude/skills/feishu-doc-write/) - 飞书文档写入 Skill 示例
- [git-commit](./claude/skills/git-commit/) - Git 智能提交 Skill 示例

---

> **提示**：Skill 的目标是让 AI 调用外部能力时"丝滑无感"——用户不需要关心依赖安装、路径配置等细节，只需表达意图即可。
