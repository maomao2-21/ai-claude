# Git 智能提交 Skill

## 概述

`git-commit` 是一个智能的 Git 提交工具，可以自动分析代码变更、生成规范的中文 commit 消息，并自动推送到远程仓库。

## 功能特性

✅ **自动化流程**
- 自动检测所有类型的变更（staged/unstaged/untracked）
- 自动添加 untracked files（无需确认）
- 自动生成符合规范的中文 commit 消息
- 自动推送到远程仓库

✅ **智能分析**
- 分析完整的 diff 内容
- 参考最近的 commit 记录保持风格一致
- 根据变更类型选择合适的 commit type

✅ **规范约束**
- 强制使用 Conventional Commits 格式
- 强制使用中文描述
- 详细的 bullet points 描述具体变更

## 使用方法

### 方法1：通过 Slash Command
```bash
/xm:gitcommit
```

### 方法2：通过 Skill（在其他命令中调用）
可以在其他 slash commands 中引用此 skill：
```markdown
allowed-tools: [..., Skill(git-commit)]
```

### 方法3：自然语言触发
```
"帮我提交代码"
"提交这些变更"
"commit 并 push"
```

## Commit 消息格式

### 基本格式
```
type(scope): 主要变更描述
- 具体变更1的详细描述
- 具体变更2的详细描述
- 具体变更3的详细描述
```

### Type 类型说明

| Type | 说明 | 使用场景 |
|------|------|---------|
| `feat` | 新功能 | 添加新的功能模块或特性 |
| `fix` | 修复问题 | 修复 bug 或错误 |
| `refactor` | 重构代码 | 代码重构，不改变功能 |
| `docs` | 文档更新 | 更新文档、注释 |
| `style` | 代码格式 | 代码格式调整，不影响功能 |
| `test` | 测试相关 | 添加或修改测试 |
| `chore` | 构建/工具 | 构建脚本、工具配置等 |

### 示例

**新功能：**
```
feat(auth): 添加用户认证功能模块
- 实现JWT token认证逻辑
- 添加用户登录和注册接口
- 创建认证中间件和测试用例
```

**Bug修复：**
```
fix(order): 修复订单处理中的空指针异常
- 添加订单对象null值检查
- 优化异常处理逻辑
```

**代码重构：**
```
refactor(service): 重构订单服务代码结构
- 提取公共方法到BaseService
- 优化依赖注入方式
- 简化订单状态流转逻辑
```

## 工作流程

1. **检测变更**
   - 获取 git status 状态
   - 列出所有 unstaged、staged、untracked 文件
   - 获取完整的 diff 内容

2. **自动添加文件**
   - 如果存在 untracked files，自动执行 `git add -A`
   - 如果需要，自动 stage unstaged changes

3. **分析变更**
   - 分析 diff 内容了解变更性质
   - 查看最近的 commit 记录作为参考
   - 确定合适的 commit type

4. **生成消息**
   - 生成符合规范的中文 commit 消息
   - 包含主题行和详细的 bullet points

5. **提交推送**
   - 执行 `git commit -m "消息"`
   - 执行 `git push`

## 注意事项

⚠️ **自动添加文件**
- 所有 untracked files 会被自动添加
- 请确保 `.gitignore` 配置正确
- 不应提交的文件请提前排除

⚠️ **推送权限**
- 需要对远程仓库有推送权限
- 确保已正确配置 Git 认证

⚠️ **网络连接**
- 推送操作需要网络连接
- 如遇超时，请检查网络设置

⚠️ **冲突处理**
- 如远程有新提交，可能需要先 pull
- 复杂冲突需要手动解决

## 环境要求

- ✅ Git 已安装（2.x 或更高版本）
- ✅ 已配置 Git 用户名和邮箱
- ✅ 当前目录是有效的 Git 仓库
- ✅ 已设置远程仓库并有推送权限

## 故障排除

### 问题：推送失败 "rejected"
**原因**：远程分支有新的提交

**解决**：
```bash
git pull --rebase
git push
```

### 问题：找不到远程仓库
**原因**：未配置 remote 或 remote URL 错误

**解决**：
```bash
git remote -v  # 查看remote配置
git remote add origin <url>  # 添加remote
```

### 问题：提交消息不满意
**解决**：
```bash
git commit --amend  # 修改最近的提交消息
```

### 问题：不想提交某些文件
**解决**：
```bash
# 添加到 .gitignore
echo "file_to_ignore" >> .gitignore

# 或手动 unstage
git reset HEAD file_to_unstage
```

## 与 /xm:gitcommit 命令的关系

此 Skill 是 `/xm:gitcommit` 命令的核心实现逻辑：

- **Command**：提供用户交互界面和上下文（通过 `!` 语法获取 git 信息）
- **Skill**：提供可复用的核心能力，可被其他命令或工作流调用

这种设计让 git commit 功能可以被灵活地集成到其他工作流中，例如：
- 在 bugfix 完成后自动提交
- 在 code review 通过后自动提交
- 在测试通过后自动提交

## 最佳实践

1. **小步提交**：频繁提交小的、完整的变更
2. **清晰描述**：确保 commit 消息准确描述变更
3. **测试验证**：提交前确保代码可以正常运行
4. **及时推送**：避免长时间的本地积累
5. **遵循规范**：保持团队 commit 风格一致

## 相关资源

- [Conventional Commits](https://www.conventionalcommits.org/)
- [Git Best Practices](https://git-scm.com/book/en/v2)
- [如何写好 Git Commit Message](https://chris.beams.io/posts/git-commit/)
