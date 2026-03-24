---
description: "读取飞书文档内容并在终端显示（不保存文件）"
allowed-tools: ["Bash"]
argument-hint: "<飞书文档链接>"
---

# 飞书文档读取命令 (feishu-doc-read)

## 功能概述

`/xm:feishu-doc-read` 是一个轻量级的飞书文档读取工具，用于快速获取飞书文档内容并在终端显示，**不保存任何文件**。

### 支持的飞书文档类型
- 知识库文档 (wiki): `https://summerfarm.feishu.cn/wiki/xxx`
- 旧版文档 (doc): `https://summerfarm.feishu.cn/docs/xxx`
- 新版文档 (docx): `https://summerfarm.feishu.cn/docx/xxx`

### 核心特点
- **仅读取显示**：只在终端显示内容，不生成文件
- **极简参数**：只需要一个飞书文档链接
- **快速查看**：适合快速浏览文档内容
- **跨平台兼容**：支持 Windows/Linux/macOS

## 使用方法

### 基础语法

```bash
/xm:feishu-doc-read <飞书文档链接>
```

### 参数说明

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `<飞书文档链接>` | string | 是 | 完整的飞书文档URL |

### 可选功能

**图片读取支持**：
- 底层 skill.js 支持 `--with-images` 参数，可以读取文档中的图片并转换为base64格式
- 适用于支持多模态的模型（如 Claude Sonnet、Opus 等）
- 如果使用不支持多模态的模型，图片会显示为 `[图片]` 占位符
- 图片下载失败时不会中断流程，会继续处理其他内容
- **默认不启用图片读取**（因为并非所有模型都支持多模态）

### 使用示例

```bash
# 读取知识库文档
/xm:feishu-doc-read https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld

# 读取旧版文档
/xm:feishu-doc-read https://summerfarm.feishu.cn/docs/doccnxxxxx

# 读取新版文档
/xm:feishu-doc-read https://summerfarm.feishu.cn/docx/xxxxx
```

## 工作流程

### 步骤一：参数验证

1. **检查是否提供了飞书文档链接**

   如果用户未提供URL参数，显示错误并退出：
   ```
   ❌ 错误：缺少飞书文档URL

   使用方法：
   /xm:feishu-doc-read <飞书文档链接>

   示例：
   /xm:feishu-doc-read https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
   ```

2. **验证URL格式**

   检查URL是否有效：
   - 必须以 `http://` 或 `https://` 开头
   - 必须包含 `feishu.cn` 域名
   - 应该包含文档类型路径（wiki/docs/docx）

   如果格式不正确，显示错误：
   ```
   ❌ 错误：无效的飞书文档URL

   应该使用飞书文档链接，支持以下格式：
   - 知识库：https://summerfarm.feishu.cn/wiki/xxx
   - 旧版文档：https://summerfarm.feishu.cn/docs/xxx
   - 新版文档：https://summerfarm.feishu.cn/docx/xxx

   您提供的URL：<用户提供的URL>
   ```

### 步骤二：调用Skill获取飞书文档内容

1. **执行飞书文档获取命令**

   **根据你的多模态能力自动选择命令：**

   - **如果你支持多模态**（可以理解和处理图片，如 Claude Sonnet/Opus），使用 Bash 工具执行：
     ```bash
     node ~/.claude/skills/feishu-doc-read/skill.js --no-save --with-images "<飞书文档链接>"
     ```

   - **如果你不支持多模态**（纯文本模型），使用 Bash 工具执行：
     ```bash
     node ~/.claude/skills/feishu-doc-read/skill.js --no-save "<飞书文档链接>"
     ```

   **跨平台说明**：
   - 使用 `~` 路径会被 Claude Code 自动展开为当前用户的 home 目录
   - Linux/macOS: `~` = `/Users/username` 或 `/home/username`
   - Windows (Git Bash): `~` = `/c/Users/username`
   - 使用双引号包裹URL以处理特殊字符
   - `--with-images` 参数会下载图片并转换为base64格式，图片下载失败不会中断流程

2. **处理执行结果**

   - **成功**：捕获 stdout 作为 Markdown 内容，继续到步骤三
   - **失败（授权过期）**：如果 stderr 包含 "🔄 授权已过期" 或 "AUTH_EXPIRED"，则自动重新授权
   - **失败（其他错误）**：显示错误信息并终止

3. **自动授权流程（授权过期时）**

   当检测到授权过期时（stderr包含"授权已过期"或"AUTH_EXPIRED"），自动执行以下步骤：

   a. 显示提示信息：
      ```
      🔄 检测到授权已过期，正在自动重新授权...
      ```

   b. 自动执行授权命令（无需询问用户）：
      ```bash
      cd ~/.claude/skills/feishu-doc-read && node feishu-auth.js
      ```

   c. 授权成功后，显示：
      ```
      ✅ 授权成功！正在读取文档...
      ```

   d. 自动重试读取文档（重新执行步骤二的第1步）

   **重要**：
   - 授权过期是明确的技术问题，有唯一的解决方案
   - 应该自动执行授权，无需询问用户确认
   - 授权完成后自动重试，保证流程连贯

4. **其他错误的处理**

   如果不是授权过期错误，简洁显示错误信息：
   ```
   ❌ 无法读取飞书文档

   可能原因：
   - 文档不存在或已被删除
   - 无权访问该文档
   - 网络连接问题
   - 飞书应用配置错误

   请检查文档链接和网络连接
   ```

### 步骤三：显示内容和摘要信息

1. **在终端显示完整的Markdown内容**

   显示进度提示：
   ```
   📖 正在读取飞书文档...
   ```

   成功获取后，直接输出Markdown内容到终端

2. **提取文档元数据**

   - 从Markdown内容中提取第一个 `#` 标题作为文档标题
   - 计算内容大小（字符数或KB）
   - 记录获取时间戳

3. **显示摘要信息**

   内容显示完成后，在末尾显示摘要：
   ```
   ---
   📊 文档信息
   - 标题：支付渠道管理系统技术方案
   - 大小：约 15.2 KB
   - 读取时间：2025-11-27 10:30:00
   - 耗时：2.1s

   💾 如需导出文件，请使用：
   /xm:export-feishu <URL>
   ```

## 错误处理

### 错误1：缺少URL参数

**触发条件**：用户未提供任何参数

**错误信息**：
```
❌ 错误：缺少飞书文档URL

使用方法：
/xm:feishu-doc-read <飞书文档链接>

示例：
/xm:feishu-doc-read https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
```

---

### 错误2：URL格式不正确

**触发条件**：URL不是有效的飞书文档链接

**错误信息**：
```
❌ 错误：无效的飞书文档URL

应该使用飞书文档链接，支持以下格式：
- 知识库：https://summerfarm.feishu.cn/wiki/xxx
- 旧版文档：https://summerfarm.feishu.cn/docs/xxx
- 新版文档：https://summerfarm.feishu.cn/docx/xxx

您提供的URL：<实际提供的URL>
```

---

### 错误3：飞书配置缺失

**触发条件**：环境变量未配置或skill执行失败

**错误信息**：
```
❌ 错误：无法获取飞书文档内容

可能的原因：
1. 应用权限不足
   - 应用未获得 wiki:wiki:readonly 权限
   - 应用未获得 docx:document:readonly 权限

2. 文档访问问题
   - 文档不存在或已被删除
   - 无权访问该文档
   - 网络连接问题

解决方案：
1. 访问 https://open.feishu.cn/ 配置应用权限

2. 确认文档链接和访问权限
```

## 使用场景

### 场景1：快速浏览文档

```bash
/xm:feishu-doc-read https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
```

**输出**：在终端显示完整文档内容，无文件生成

**适用于**：
- 快速浏览技术方案
- 查看PRD文档概要
- 复制部分文档内容

---

### 场景2：集成到其他命令中

其他自定义命令可以调用此命令获取飞书文档内容，例如：
- `/xm:prd-to-context` 可以先用此命令读取内容
- `/xm:prd-analyze` 可以先用此命令获取PRD内容
- 自定义的文档处理流程

---

### 场景3：验证文档链接

在正式使用文档链接之前，先用此命令验证链接是否有效：
```bash
/xm:feishu-doc-read https://summerfarm.feishu.cn/wiki/xxx
```

## 注意事项

1. **不保存文件**
   - 此命令只显示内容，不会在本地创建任何文件
   - 如需保存文件，请使用 `/xm:export-feishu` 命令

2. **内容显示**
   - 内容会直接输出到终端，可能很长
   - 终端支持滚动查看和复制
   - 可以使用终端的搜索功能（通常是 Ctrl+F）查找关键词

3. **网络要求**
   - 需要能够访问飞书服务（feishu.cn）
   - 确保网络连接正常

4. **权限要求**
   - 需要配置飞书应用的 APP_ID 和 APP_SECRET
   - 应用需要有相应的文档读取权限
   - 用户需要有文档的访问权限

5. **与 export 命令的区别**
   - `read-feishu`：只读取显示，速度快，无文件生成
   - `export-feishu`：读取并保存为MD和JSON文件到当前目录

## 常见问题

### Q1：为什么不直接保存文件？

A：此命令的设计理念是**轻量快速**，专注于快速查看内容。如果需要保存文件，请使用 `/xm:export-feishu` 命令。

---

### Q2：可以同时查看多个文档吗？

A：此命令一次只能查看一个文档。如果需要查看多个，需要多次执行命令。

---

### Q3：内容太长怎么办？

A：
- 使用终端的滚动功能查看完整内容
- 使用终端的搜索功能（Ctrl+F 或 Cmd+F）查找关键词
- 或者使用 `/xm:export-feishu` 命令保存为文件后查看

---

### Q4：与SKILL自动触发有什么区别？

A：
- **SKILL自动触发**：Claude根据自然语言判断是否调用，可能不够精确
- **read-feishu命令**：显式调用，执行可靠，意图明确

## 与其他功能的关系

### 与 export-feishu 命令的关系
- `read-feishu`：仅读取显示
- `export-feishu`：读取并保存文件

### 与飞书SKILL的关系
- 底层都使用 `feishu-doc-read` Skill
- 命令提供显式、可靠的调用方式
- SKILL继续支持自动触发

### 与其他命令的集成
现有的 `/xm:prd-to-context`、`/xm:init-tech-docs`、`/xm:prd-analyze` 等命令会继续使用当前的实现方式（直接调用skill.js），不受影响。

---

**命令创建时间**：2025-11-27
**命令版本**：v1.0
