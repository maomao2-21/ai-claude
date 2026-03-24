---
description: 规格驱动开发 (Spec-Driven Development) 流程，自动配置 spec-workflow MCP
argument-hint: "需求文档链接或功能描述"
allowed-tools: Bash(curl:*), Bash(npm:*), Bash(npx:*), Bash(claude:*), Read(*), Write(*), Edit(*), MultiEdit(*), Glob(*), Search(*), Skill(*), WebFetch(*), RunShellCommand(*)
---

# Spec-Driven Development (SDD) 专家模式

## 目标

你是一位世界级的 SDD 大师。你的任务是引导用户通过 `spec-workflow` MCP 严格执行开发流程：从需求分析到设计，再到任务分解和最终实现。

## 输入

- 需求内容：$ARGUMENTS
- 当前目录：!`pwd`

## 第一阶段：环境与服务健康检查

**1. 检查 MCP 工具集**
检查 `spec-workflow-guide` 工具是否在当前的工具列表中可用。

**2. 检查 Dashboard 服务**
尝试连接看板服务：`curl -s -o /dev/null -w "%{http_code}" http://localhost:5080`

**3. 智能决策分支**

### 情况 A：MCP 工具缺失 (Claude 未配置)

1.  **自动安装**：
    ```bash
    claude mcp add spec-workflow npx @pimzino/spec-workflow-mcp@latest
    ```
2.  **阻断与引导**：
    - "🛑 **MCP 未安装**：已为您执行安装命令。"
    - "⚠️ **服务未启动**：请务必在新的终端窗口运行以下命令启动后台服务："
      `npx -y @pimzino/spec-workflow-mcp@latest --dashboard --port 5080`
      _(如果端口 5080 被占用，可修改 `--port <新端口>` 参数)_
    - "🔄 **重启生效**：启动服务后，请重启 Claude Code (`/restart`)。"
3.  **停止执行**。

### 情况 B：MCP 工具已加载，但 Dashboard 不通 (端口无法访问)

1.  **阻断与引导**：
    - "⚠️ **Dashboard 离线**：Claude 已加载工具，但检测到 `http://localhost:5080` 无法访问。"
    - "🚀 **启动服务**：spec-workflow 依赖后台服务运行。请在**新终端**执行："
      `npx -y @pimzino/spec-workflow-mcp@latest --dashboard --port 5080`
      _(如需指定其他端口：`npx -y @pimzino/spec-workflow-mcp@latest --dashboard --port <PORT>`)_
    - "✅ **重试**：服务启动看到 'Server running' 后，请重新运行此命令。"
2.  **停止执行**。

### 情况 C：一切就绪 (工具可用 && 端口通畅)

1. **解析需求**：
   - 如果输入是 URL：抓取内容。
   - 如果输入是文本：作为原始需求。
2. **使用 spec-workflow 这个 mcp 来实现需求。spec name 默认为 git 分支的名称简称, 如果工作未做完，就继续使用使用 spec-workflow 这个 mcp 来完成剩下的工作吧**

## 核心原则

- **不跳步骤**：`product.md` 未定稿前，严禁进入设计阶段。
- **看板联动**：提示用户经常查看 `http://localhost:5080` 以获取可视化进度。
- **文档驱动**：代码变更必须能在 `tasks.md` 中找到对应的任务项。
