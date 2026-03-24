# CR 流程重构任务清单

## 一、需求概述
重构代码评审 (CR) 流程，在提供 MR 链接的情况下：
1. 先获取 MR 的详细信息（分支、发起人、评论等）。
2. 若需重新评审（代码有新 commit），则先 resolve 所有旧评论（全局和行内）。
3. 将最近至多 3 条全局评论加入本次评审上下文，以便追踪历史问题修复情况。
4. 保持核心 CR 流程（对比 diff、产出报告、批判性审查、发布评论）不变。

## 二、涉及文件清单
- `claude/commands/xm/cr-universal.md`: 重构核心编排逻辑。
- `claude/skills/list-mr-details/scripts/get_mr_detail.sh`: 增加返回最近 3 条全局评论（目前返回 2 条）。
- `claude/skills/post-mr-comments/post_comment.sh`: 现有工具，无需修改（已支持 GLOBAL_COMMENT 自动 resolve）。
- `claude/skills/post-mr-comments/resolve_all_comments.sh`: 重构后的工具，支持同时解决行内和全局评论。

## 三、开发任务列表

| 编号 | 任务描述 | 涉及文件 | 优先级 | 依赖 |
|------|----------|----------|--------|------|
| 1 | 修改 `get_mr_detail.sh` 使其返回最近 3 条全局评论 | `get_mr_detail.sh` | 高 | 无 |
| 2 | 更新 `cr-universal.md` 中的步骤 1：增加对评论、发起人等信息的获取说明 | `cr-universal.md` | 中 | 1 |
| 3 | 在 `cr-universal.md` 步骤 1.5 判断需要重审后，增加 resolve 所有旧评论的步骤 | `cr-universal.md` | 高 | 2 |
| 4 | 修改 `cr-universal.md` 步骤 2：将历史 3 条评论加入 Subagent 任务上下文 | `cr-universal.md` | 高 | 3 |
| 5 | 验证 MR 模式下的全流程：获取详情 -> 判断版本 -> Resolve 旧评论 -> 历史上下文评审 -> 发布新报告 | `cr-universal.md` | 高 | 4 |

## 四、接口变更说明
- `list-mr-details` 返回的 JSON 结构中，`recentComments` 数组长度从最多 2 条增加到最多 3 条。

## 五、测试计划

| 编号 | 测试场景 | 前置条件 | 操作步骤 | 预期结果 | 测试数据 |
|------|----------|----------|----------|----------|----------|
| 1 | 获取最近 3 条评论 | MR 有 3 条以上全局评论 | 运行 `get_mr_detail.sh` | JSON 中 `recentComments` 长度为 3 | 现有 MR 链接 |
| 2 | 重新评审时自动 Resolve | MR 有新 commit，且有未 resolve 的行内评论 | 运行 `xm:cr-universal` | 之前的行内评论被 resolve，发布新全局报告 | 现有 MR 链接 |
| 3 | 包含历史评论上下文 | MR 有之前的全局评审报告 | 运行 `xm:cr-universal` | Subagent 的 prompt 中包含历史评论内容 | 现有 MR 链接 |
