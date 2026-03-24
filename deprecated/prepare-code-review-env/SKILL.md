---
name: prepare-code-review-env
description: 智能准备代码审查环境，自动处理分支切换、代码同步和变更管理，支持跨平台执行
allowed-tools: [Bash]
---

# 代码审查环境准备工具

## 功能描述

此 Skill 可以智能地准备代码审查环境，自动完成以下操作：
- 检测当前分支状态和未提交变更
- 自动暂存(stash)当前未提交的变更
- 检测并切换到默认分支(main/master)
- 拉取最新的默认分支代码
- 切换回原开发分支
- 恢复暂存的变更，遇到冲突时优先保留本地代码
- **生成当前分支与默认分支的差异报告**
- 显示详细的代码变更摘要和完整diff内容

## 跨平台支持

该技能支持所有主流操作系统：
- **macOS/Linux** - 使用 `prepare.sh` 脚本
- **Windows (批处理)** - 使用 `prepare.bat` 脚本
- **Windows (PowerShell)** - 使用 `prepare.ps1` 脚本（推荐）

## 重要使用说明

### 执行位置要求
**必须在当前工作目录（即Git项目目录）下执行该脚本**，而不是cd到Skill所在的目录！

**正确用法**：
```bash
# macOS/Linux - 用户在项目目录中（如：/Users/name/project）
bash ~/.claude/skills/prepare-code-review-env/prepare.sh

# Windows (批处理) - 用户在项目目录中
C:\Users\name\.claude\skills\prepare-code-review-env\prepare.bat

# Windows (PowerShell) - 用户在项目目录中（推荐）
.\prepare.ps1
# 或者使用完整路径
C:\Users\name\.claude\skills\prepare-code-review-env\prepare.ps1
```

**错误用法**：
```bash
# 错误的：cd到Skill目录再执行
cd ~/.claude/skills/prepare-code-review-env
bash prepare.sh
```

**原因**：脚本会在当前目录执行Git操作，如果不在实际的Git项目目录中，会报错"当前目录不是Git仓库"。

## 注意事项

1. **网络依赖**：需要网络连接来执行 `git pull` 操作
2. **权限要求**：需要对代码仓库的读写权限
3. **Git版本**：建议使用较新版本的Git以获得最佳兼容性
4. **分支名称**：自动检测默认分支，如失败会尝试常见的分支名称
5. **冲突处理**：优先保留本地变更，但复杂冲突可能需要手动解决
6. **执行位置**：必须在Git项目目录中执行，使用脚本的完整路径
7. **Diff内容**：显示的是**当前分支与默认分支的差异**，不是工作区变更
8. **远程仓库**：如果没有远程仓库，会自动跳过pull操作
9. **本地分支**：支持在没有远程仓库时使用本地分支进行对比

## 故障排除

### 常见问题
- **"当前目录不是Git仓库"** - 需要在Git仓库目录中执行，使用脚本的完整路径，不要cd到Skill目录
- **"无法确定默认分支"** - 检查remote配置或手动指定分支
- **"网络连接可能有问题"** - 检查网络设置和Git代理配置
- **"无法恢复stash的更改"** - 使用 `git stash list` 和 `git stash pop` 手动处理
- **"无代码变更"或diff为空** - 这表示当前分支与默认分支没有差异，检查是否在正确的分支上

### 调试建议
- 使用 `--verbose` 参数查看详细操作日志
- 检查Git配置：`git remote -v`
- 验证分支状态：`git branch -a`
- 查看stash列表：`git stash list`