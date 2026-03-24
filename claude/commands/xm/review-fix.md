---
allowed-tools: Bash(java:*), Bash(mvn:*), Bash(python:*), Bash(python3:*), Bash(uv run:*), Bash(find:*), Bash(grep:*), Bash(sed:*), Bash(cut:*), Bash(head:*), Bash(ls:*), Bash(cat:*), Bash(echo:*), Bash(awk:*), Bash(mktemp:*), Bash(rm:*), Read(*), Write(*), Edit(*), MultiEdit(*), Glob(*), Search(*), Skill(*), Skill(memory:memory-search)
description: 修复代码评审(Code Review)发现的问题
argument-hint: "Code Review的修复建议内容"
---

## Context

- 应用的当前路径: !`pwd`
- Code Review 修复建议：$ARGUMENTS

## 核心指令

- **回顾项目 Memory**（推荐）：使用 `/memory:memory-search` 搜索项目历史决策和编码规范，确保修复方案符合项目约定
  > 如果提示 skill 不存在，请运行 `setup_claude_code.sh` 安装 Memory Plugin。

- **批判性分析与验证（至关重要）**：

  - **不要盲目执行修复建议**。首先深入分析相关代码文件，结合上下文判断 Code Review 提出的问题是否真的存在，或者建议的优化方向是否真正合理。
  - **如果建议不成立**：请务必停止修复尝试，并向用户详细说明为什么不需要修复（例如：AI 误报、特定业务场景的预期行为、过度优化等）。
  - **如果建议成立**：确认问题范围，制定修复计划。

- **执行修复**：

  - 仅在确认建议合理且问题存在的情况下，进行代码修改。
  - 修复方案应兼顾性能、可读性和可维护性，避免引入新的问题。

- **验证与测试**：

  - **测试用例应该至少包含两个场景**：
    - **异常场景**：精准复现代码审核员反馈的 bug
    - **正常场景**：验证修复后的正常逻辑
  - 编写或更新单元测试以验证修复效果（使用 mysql-executor skill 来获取数据库中的数据进行测试）
  - 优先使用集成测试，这样的测试结果才具有说服力。
  - 运行测试：使用 `mvn-tester` skill 运行单元测试，确保测试通过。
  - 覆盖率检查：使用 `openclover` skill 检查代码覆盖率，确保修复逻辑已被测试覆盖。

- **总结**：
  - 总结处理结果。如果是拒绝修复，说明理由；如果是执行修复，总结修改内容、关联的测试用例及运行结果。
