---
name: git-commit
description: 智能Git提交工具，自动分析代码变更，生成中文commit消息并推送到远程仓库
allowed-tools: [Bash]
---

# Git 智能提交工具

## 功能描述

此 Skill 可以智能地处理 Git 提交流程，自动完成以下操作：
- 分析当前仓库的所有变更（staged、unstaged、untracked）
- 自动暂存需要提交的文件
- 生成符合规范的中文 commit 消息
- 创建提交并推送到远程仓库

## 核心特性

### 1. 智能变更分析
- 自动检测 staged changes（已暂存的变更）
- 自动检测 unstaged changes（未暂存的变更）
- 自动检测 untracked files（未跟踪的新文件）
- 完整展示变更的 diff 内容

### 2. 自动化文件管理
- **自动添加 untracked files**：无需用户确认，直接使用 `git add -A` 添加所有新文件
- **智能暂存变更**：根据需要自动 stage unstaged changes
- **统一提交**：确保所有变更都包含在一次提交中

### 3. 规范的中文 Commit 消息

**格式标准**：
```
type(scope): 主要变更描述
- 具体变更1的详细描述
- 具体变更2的详细描述
- 具体变更3的详细描述
```

**Type 类型**：
- `feat` - 新功能
- `fix` - 修复问题
- `refactor` - 重构代码
- `docs` - 文档更新
- `style` - 代码格式调整
- `test` - 测试相关
- `chore` - 构建/工具相关

**消息要求**：
- 必须使用中文
- 遵循 Conventional Commits 规范
- 主题行简洁明了
- Bullet points 详细描述每个具体变更

### 4. 自动推送
提交完成后自动执行 `git push` 推送到远程仓库

## 执行流程

1. **获取 Git 状态**
   ```bash
   git status --porcelain
   git diff --name-only
   git diff --cached --name-only
   git ls-files --others --exclude-standard
   ```

2. **获取完整 Diff**
   ```bash
   git diff --cached  # staged changes
   git diff           # unstaged changes
   ```

3. **获取上下文信息**
   ```bash
   git branch --show-current  # 当前分支
   git log --oneline -5       # 最近的提交记录
   git config user.name       # Git用户信息
   git config user.email
   ```

4. **分析并添加文件**
   - 如果有 untracked files：自动执行 `git add -A`
   - 如果有 unstaged changes：根据需要执行 `git add`

5. **生成 Commit 消息**
   基于变更内容，智能生成符合规范的中文消息

6. **提交并推送**
   ```bash
   git commit -m "生成的消息"
   git push
   ```

## 使用示例

### 示例1：提交新功能
```
用户："帮我提交代码"

执行流程：
1. 检测到3个 unstaged changes + 2个 untracked files
2. 自动执行 git add -A 添加所有文件
3. 分析变更：添加了用户认证模块
4. 生成消息：
   feat(auth): 添加用户认证功能模块
   - 实现JWT token认证逻辑
   - 添加用户登录和注册接口
   - 创建认证中间件和测试用例
5. 执行 git commit 和 git push
```

### 示例2：修复Bug
```
用户："提交这个bug修复"

执行流程：
1. 检测到1个 staged change
2. 分析变更：修复了空指针异常
3. 生成消息：
   fix(order): 修复订单处理中的空指针异常
   - 添加订单对象null值检查
   - 优化异常处理逻辑
4. 执行提交和推送
```

### 示例3：重构代码
```
用户："commit"

执行流程：
1. 检测到多个文件的变更
2. 分析变更：代码结构优化
3. 生成消息：
   refactor(service): 重构订单服务代码结构
   - 提取公共方法到BaseService
   - 优化依赖注入方式
   - 简化订单状态流转逻辑
4. 执行提交和推送
```

## 技术优势

- **零手动操作**：完全自动化，无需用户手动 add、commit、push
- **智能分析**：基于实际变更内容生成准确的 commit 消息
- **规范约束**：强制使用中文和 Conventional Commits 格式
- **上下文感知**：参考最近的提交记录，保持消息风格一致
- **错误处理**：自动处理冲突和错误情况

## 注意事项

1. **自动添加文件**：所有 untracked files 会被自动添加，请确保没有不应提交的文件
2. **网络依赖**：需要网络连接来执行 `git push` 操作
3. **权限要求**：需要对代码仓库的推送权限
4. **冲突处理**：如遇推送冲突，可能需要先 pull 再 push
5. **消息语言**：强制使用中文，符合团队规范

## 环境要求

- Git 已正确安装和配置
- 已设置 Git 用户名和邮箱
- 已配置远程仓库和推送权限
- 当前目录是有效的 Git 仓库

## 常见问题

### 问题1：推送失败
**可能原因**：
- 远程分支有新的提交
- 网络连接问题
- 权限不足

**解决方案**：
- 先执行 `git pull` 获取最新代码
- 检查网络连接和代理设置
- 验证仓库推送权限

### 问题2：提交消息不符合预期
**解决方案**：
- 使用 `git commit --amend` 修改最近的提交消息
- 确保变更内容清晰明确

### 问题3：不想提交某些文件
**解决方案**：
- 将不想提交的文件添加到 `.gitignore`
- 或在执行前手动 unstage 特定文件

## 最佳实践

1. **提交前检查**：确保当前变更是完整且有意义的
2. **分组提交**：相关的变更放在一起提交，不相关的分开提交
3. **测试验证**：提交前确保代码可以正常运行
4. **及时推送**：尽快推送到远程，避免长时间的本地积累
5. **消息规范**：保持团队 commit 消息风格的一致性
