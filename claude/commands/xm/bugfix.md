---
allowed-tools: Bash(java:*), Bash(mvn:*), Bash(python:*), Bash(python3:*), Bash(uv run:*), Bash(find:*), Bash(grep:*), Bash(sed:*), Bash(cut:*), Bash(head:*), Bash(ls:*), Bash(cat:*), Bash(echo:*), Bash(awk:*), Bash(mktemp:*), Bash(rm:*), Read(*), Write(*), Edit(*), MultiEdit(*), Glob(*), Search(*), Skill(mysql-executor), Skill(sls-log), Skill(mvn-tester), Skill(openclover), Skill(memory:memory-search)
description: 快速修复bug
argument-hint: "bug描述，或者错误日志(最好带traceid)"
---

## Context

- 应用的当前路径（工作目录，basename 为应用名）: !`pwd`
- 用户反馈的 bug 描述：$ARGUMENTS

## 核心指令

- **回顾项目 Memory**（推荐）：使用 `/memory:memory-search` 搜索相关历史，了解类似问题的修复方案和技术决策
  > 如果提示 skill 不存在，请运行 `setup_claude_code.sh` 安装 Memory Plugin。

- **分析与定位**：
  - 充分理解用户反馈的 bug 描述。
  - **日志分析**：如果用户输入中包含 TraceID（通常是 32 位十六进制字符串），请优先使用 `sls-log` skill 查询相关日志。
    - 识别 TraceID：如 `a74e64a6b9024bf6ba2517e72b744c0f`
    - 调用 `sls-log` skill；
    - 根据日志报错信息定位代码位置。
  - 使用工具深入分析相关代码文件。
  - 如果涉及数据问题，可以使用 `mysql-executor` skill 查询数据库获取真实数据样本，以辅助定位问题或构建测试数据。
- **修复方案**：
  - 提供扎实的修复方案，兼顾性能、可读性和可维护性。
- **验证与测试**：
  - 编写或更新单元测试以复现 Bug 并验证修复。**测试用例应该至少包含两个场景**：
    - **异常场景**：精准复现用户反馈的 bug
    - **正常场景**：验证修复后的正常逻辑
  - 运行测试：使用 `mvn-tester` skill 运行单元测试，确保测试通过。
  - 覆盖率检查：使用 `openclover` skill 检查代码覆盖率，确保关键逻辑已被覆盖。
- **总结**：总结修复方案，包括修复的 bug、修复的方案、测试的用例、测试的结果。
