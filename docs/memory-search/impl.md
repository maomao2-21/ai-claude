# Memory Search Skill 技术方案

## 功能描述

创建一个 `memory-search` skill，用于搜索 Claude Code 运行时 repo 的 memory 内容，帮助 Claude 快速回顾项目的历史决策和用户偏好。

### 核心能力

1. **Memory 文件搜索**：使用 grep 搜索 `.claude/memory/*.md` 中的内容
2. **Git 历史搜索**：使用 `git log --grep` 搜索 commit 历史中的相关信息
3. **结果合并汇总**：将两种搜索结果整合，返回结构化的 Markdown 格式

### 使用场景

- Claude 需要回顾之前的技术决策
- 查找用户偏好和项目约定
- 搜索项目历史中的功能变更记录

## 系统现状

### 现有 Memory 系统

- Memory 文件位置：`{cwd}/.claude/memory/`
- 主 Memory 文件：`memory.md`（汇总所有记录，限制 1000 行）
- 每日 Memory 文件：`memory-{yyyyMMdd}.md`（详细的 session 记录）
- Memory 条目格式：`- [偏好/决策/变更] 描述 (日期)`

### 现有 Skills 结构

- Skills 目录：`claude/skills/`
- 每个 skill 包含：`SKILL.md`（定义文件）+ `run.sh`（执行脚本）
- Frontmatter 格式：`name`, `description`, `allowed-tools`

## 实现方案

### 目录结构

```
claude/skills/memory-search/
├── SKILL.md          # Skill 定义文件
└── run.sh            # 搜索脚本
```

### 搜索逻辑

#### 1. Memory 文件搜索（主要）

```bash
# 搜索所有 memory 文件
grep -rni "$keyword" .claude/memory/*.md 2>/dev/null
```

- 支持多关键词搜索（AND 逻辑）
- 高亮匹配内容
- 按文件分组展示

#### 2. Git Log 搜索（辅助）

```bash
# 搜索 commit message
git log --grep="$keyword" -n 50 --oneline --all
```

- 支持多关键词搜索
- 限制返回数量（默认 50 条）
- 显示 commit hash 和 message

#### 3. 结果合并

- 优先展示 Memory 文件中的匹配
- 其次展示 Git 历史中的匹配
- 返回 Markdown 格式，便于阅读

### 输入参数

| 参数 | 必填 | 说明 |
|------|------|------|
| `keywords` | 是 | 搜索关键词，多个用空格分隔 |
| `--memory-only` | 否 | 仅搜索 memory 文件 |
| `--git-only` | 否 | 仅搜索 git 历史 |
| `--limit` | 否 | git log 返回数量限制（默认 50） |

### 输出格式

```markdown
## Memory 搜索结果

### memory.md
- [决策] 使用 hooks 机制实现 memory 系统 (2025-02-03)
- [偏好] 禁止添加冗余注释 (2025-02-04)

### memory-20250204.md
- [变更] 新增 LLM 智能清理功能 (2025-02-04)

---

## Git 历史匹配

| Commit | Message |
|--------|---------|
| abc1234 | feat(memory): 新增 memory hook 脚本 |
| def5678 | fix: 修复 memory 清理逻辑 |
```

## 关键实现点

1. **多关键词搜索**：支持空格分隔的多个关键词，使用 AND 逻辑
2. **容错处理**：memory 目录不存在时优雅降级
3. **结果去重**：避免重复显示相同内容
4. **性能优化**：限制搜索结果数量，避免输出过长

## 测试用例

### 测试 1：基本搜索

```bash
bash ~/.claude/skills/memory-search/run.sh "hook"
```

期望：返回包含 "hook" 的 memory 条目和 git commit

### 测试 2：多关键词搜索

```bash
bash ~/.claude/skills/memory-search/run.sh "memory LLM"
```

期望：返回同时包含 "memory" 和 "LLM" 的结果

### 测试 3：仅搜索 Memory

```bash
bash ~/.claude/skills/memory-search/run.sh "偏好" --memory-only
```

期望：仅返回 memory 文件中的匹配

### 测试 4：无匹配结果

```bash
bash ~/.claude/skills/memory-search/run.sh "不存在的关键词xyz123"
```

期望：返回"无匹配结果"提示

### 测试 5：Memory 目录不存在

在没有 `.claude/memory/` 的目录执行搜索

期望：优雅提示，仅返回 git 历史结果
