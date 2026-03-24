---
allowed-tools: Bash(git add:*), Bash(git status:*), Bash(git commit:*), Bash(git push:*), Bash(git log:*), Bash(git branch:*), Bash(git diff:*), Bash(git remote:*), Bash(git config:*), Bash(git rev-parse:*)
description: 编写git commit消息并推送到远程仓库
model: haiku
---

## Context

- Current git status: !`git status --porcelain 2>/dev/null || echo "(not a valid git repo or empty repo)"`
- Unstaged changes: !`git diff --name-only 2>/dev/null`
- Staged changes: !`git diff --cached --name-only 2>/dev/null`
- Untracked files: !`git ls-files --others --exclude-standard 2>/dev/null`
- Full diff of staged changes: !`git diff --cached 2>/dev/null`
- Full diff of unstaged changes: !`git diff 2>/dev/null`
- Current branch: !`git branch --show-current 2>/dev/null || echo "(empty repo, no branch yet)"`
- Remote branch info: !`git remote -v 2>/dev/null || echo "(no remote configured)"`
- Recent commits: !`git log --oneline -5 2>/dev/null || echo "(empty repo, no commits yet)"`
- Repository root: !`git rev-parse --show-toplevel 2>/dev/null || pwd`
- Git user name: !`git config user.name 2>/dev/null`
- Git user email: !`git config user.email 2>/dev/null`

## Your task

Based on the above information:

1. **Analyze the changes**: Review both staged and unstaged changes to understand what modifications were made
2. **Stage files if needed**: If there are unstaged changes that should be committed, add them using `git add`
3. **Add untracked files automatically**: If there are untracked files that should be committed, automatically add them using `git add -A` without asking the user
4. **Create commit message**: Generate a concise but descriptive commit message in Chinese that accurately describes the changes
5. **Commit**: Use `git commit` to create the commit
6. **Push**: Push the commit to the remote repository using `git push`

## Shell execution constraints (important)

To reduce permission prompts in Claude Code, follow these constraints strictly:

- Do **NOT** use command substitution: `$(...)` or backticks.
- Do **NOT** use HEREDOC (`<<EOF`) for commit messages.
- Prefer simple, separate commands instead of chaining everything with `&&`.
- Build commit messages using plain `git commit -m` arguments.
- For multi-line commit content, use multiple `-m` flags (subject + bullet items), for example:
  - `git commit -m "feat(scope): 标题" -m "- 变更1" -m "- 变更2" -m "- 变更3"`

**Requirements for commit message**:

- Must be in Chinese
- Follow conventional commits format: `type(scope): 主要变更描述`
- Include detailed bullet points describing specific changes
- Each bullet point should start with `-` and describe one specific change

**Commit message format**:

```
type(scope): 主要变更描述
- 具体变更1的详细描述
- 具体变更2的详细描述
- 具体变更3的详细描述
```

**Common types**:

- `feat`: 新功能
- `fix`: 修复问题
- `refactor`: 重构代码
- `docs`: 文档更新
- `style`: 代码格式调整
- `test`: 测试相关
- `chore`: 构建/工具相关

**Example**:

```
feat(config): 更新销售订单分析配置和消息格式化优化
- 将销售订单分析AI模型从deepseek-v3-1切换为kimi-k2-turbo
- 修复useMessageFormatter中timestamp数字转换验证逻辑
- 优化消息ID格式化注释说明
```

Execute all steps automatically without asking for confirmation unless there are conflicts or errors.
