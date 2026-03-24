---
description: "同步基准分支到当前分支并推送（默认 master）"
allowed-tools: ["Read", "Edit", "Write", "Bash"]
argument-hint: "[base-branch，默认 master]"
---

# /xm:merge-master-push

用于日常分支同步：将基准分支（默认 `master`）最新代码合并到当前分支并推送远程。

## 参数

- `base-branch`（可选）：基准分支名；未提供时默认 `master`

## 使用示例

- `/xm:merge-master-push`
- `/xm:merge-master-push release`

## 执行指令

执行时请严格按以下规则操作：

1. 解析参数：将 `$ARGUMENTS` 作为 `BASE_BRANCH`；若为空则使用 `master`。
2. 使用一次 Bash 脚本完成所有步骤，脚本必须启用 `set -euo pipefail`，并打印每一步状态。
3. 预处理（失败即终止）：
   - 检查是否在 detached HEAD 状态（`git symbolic-ref -q HEAD` 失败则终止，提示"当前处于 detached HEAD 状态，请先切换到分支"）
   - 记录当前分支 `CURRENT_BRANCH`（`git rev-parse --abbrev-ref HEAD`）
   - 检查 `CURRENT_BRANCH == BASE_BRANCH`，若相同则终止并提示"当前已在基准分支，请切换到功能分支后再执行"
   - 检查工作区是否有本地改动（`git status --porcelain`）
   - 若有改动：自动执行全量临时 stash（`git stash push -u -m "temp: xm-merge-master-push $(date +%s)"`），记录 `STASHED=true`
   - 若无改动：`STASHED=false`
   - 执行 `git fetch --all --prune` 更新所有远程引用
4. 固定流程（失败即终止）：
   - Step 1：拉取当前分支最新代码（`git pull --rebase origin "$CURRENT_BRANCH"`）
     * 若失败提示："当前分支拉取失败，可能存在冲突或分支未设置上游，请手动解决"
   - Step 2：确保 BASE_BRANCH 在本地存在（`git show-ref --verify --quiet "refs/heads/$BASE_BRANCH" || git fetch origin "$BASE_BRANCH":"$BASE_BRANCH"`）
     * 若失败提示："基准分支 $BASE_BRANCH 不存在或拉取失败，请检查分支名是否正确"
   - Step 3：切换到 `BASE_BRANCH`（`git checkout "$BASE_BRANCH"`）
   - Step 4：拉取 BASE_BRANCH 最新代码（`git pull --ff-only origin "$BASE_BRANCH"`）
     * 若失败提示："基准分支无法快进合并，本地可能有额外提交，请手动处理"
   - Step 5：切回 `CURRENT_BRANCH`（`git checkout "$CURRENT_BRANCH"`）
   - Step 6：合并 `BASE_BRANCH` 到当前分支（`git merge "$BASE_BRANCH" --no-edit`）
     * 若失败提示："合并冲突，请手动解决冲突后执行：git add . && git commit && git push"
   - Step 7：推送当前分支到远程（`git push origin "$CURRENT_BRANCH"`）
     * 若失败提示："推送失败，可能远程分支已更新。本地已完成合并，请手动推送或拉取后重新推送"
5. 收尾（无论成功失败都执行）：
   - 若 `STASHED=true`，执行 `git stash pop` 恢复现场
   - 若 `stash pop` 冲突，输出提示："stash 恢复冲突，请手动解决：git status 查看冲突文件"
6. 成功后输出：
   - 已同步的基准分支和目标分支
   - `git log -1 --oneline`
   - `git status -sb`
7. 安全限制：
   - 禁止使用 `--force`、`--no-verify`、`git reset --hard`
   - 自动 stash 使用 `-u`（包含未跟踪文件），不使用 `-a`（不包含 ignored 文件）

## 建议输出格式

- `Step 1/7: 拉取当前分支最新代码...`
- `Step 2/7: 确保基准分支存在...`
- `Step 3/7: 切换到基准分支...`
- `Step 4/7: 拉取基准分支最新代码...`
- `Step 5/7: 切回当前分支...`
- `Step 6/7: 合并基准分支...`
- `Step 7/7: 推送到远程...`
- 失败时输出：`Failed at Step X: <error>` 并停止后续步骤。

## 已修复的问题

1. ✅ 第一步拉取当前分支最新代码，避免推送冲突
2. ✅ 检测 detached HEAD 状态，避免异常行为
3. ✅ 提前检查是否在基准分支上，避免无效操作
4. ✅ 初始执行 `git fetch --all` 确保远程引用最新
5. ✅ 自动处理基准分支不存在本地的情况
6. ✅ 所有关键步骤添加友好的错误提示
7. ✅ stash 恢复改为无论成功失败都执行
8. ✅ 修复 stash 引用记录方式
