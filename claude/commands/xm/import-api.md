---
allowed-tools: Bash(capi:*), Bash(ls:*), Bash(cat:*), Read(*), Glob(*)
description: 从 Apifox 或 OpenAPI URL 导入前端接口定义，生成 TypeScript 文件到 src/apix 目录
argument-hint: "OpenAPI 导出 URL（如：http://127.0.0.1:4523/export/openapi/2?version=3.0）"
---

## Context

- 应用的当前路径（工作目录）: !`pwd`
- OpenAPI 导出 URL：$ARGUMENTS

## 核心指令

- **参数验证**：
  - 检查用户是否提供了 OpenAPI URL
  - 如果未提供，提示用户输入完整的 OpenAPI 导出 URL（通常来自 Apifox 或其他 API 文档工具）
  - URL 格式示例：`http://127.0.0.1:4523/export/openapi/2?version=3.0`

- **执行导入**：
  - 使用 `capi` 命令导入接口：`capi '<URL>'`
  - 观察命令输出，获取项目名称和生成路径

- **验证结果**：
  - 检查 `src/apix` 目录下是否成功生成了接口文件
  - 列出生成的文件列表
  - 可选：读取一个示例文件，展示生成的接口结构

- **总结报告**：
  - 报告导入的项目名称
  - 报告生成的文件数量和路径
  - 提示开发者可以在代码中直接导入使用这些接口

## 注意事项

- 如果 `capi` 命令不存在，提示用户先安装 `capi` 工具
- 如果导入失败，检查 URL 是否正确，以及 API 服务是否可访问
- 生成的文件会覆盖同名的旧文件，提醒用户注意备份
