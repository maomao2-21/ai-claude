---
description: "导出飞书文档为Markdown/JSON文件到当前目录"
allowed-tools: ["Bash", "Write"]
argument-hint: "<飞书文档链接>"
---

# 飞书文档导出命令 (feishu-doc-export)

## 功能概述

`/xm:feishu-doc-export` 是一个飞书文档导出工具，用于将飞书文档内容导出为本地文件，**自动保存到当前工作目录**。

### 支持的飞书文档类型
- 知识库文档 (wiki): `https://summerfarm.feishu.cn/wiki/xxx`
- 旧版文档 (doc): `https://summerfarm.feishu.cn/docs/xxx`
- 新版文档 (docx): `https://summerfarm.feishu.cn/docx/xxx`

### 核心特点
- **双格式导出**：同时生成Markdown和JSON两种格式
- **固定位置**：自动保存到当前工作目录
- **极简参数**：只需要一个飞书文档链接
- **跨平台兼容**：支持 Windows/Linux/macOS

## 使用方法

### 基础语法

```bash
/xm:feishu-doc-export <飞书文档链接>
```

### 参数说明

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `<飞书文档链接>` | string | 是 | 完整的飞书文档URL |

### 可选功能

**图片导出支持**：
- 在底层调用 skill.js 时添加 `--with-images` 参数，可以将文档中的图片下载并转换为base64格式嵌入到Markdown文件中
- 适用于需要完整保存文档内容的场景
- 如果不添加此参数，图片会显示为 `[图片]` 占位符
- 图片下载失败时不会中断导出流程，会继续处理其他内容

### 输出文件

命令会在**当前工作目录**自动生成两个文件：

1. **`{文档标题}_content.md`** - Markdown格式文件
   - 包含文档的完整内容
   - 使用标准Markdown格式
   - 便于阅读和编辑

2. **`{文档标题}_raw.json`** - JSON格式文件
   - 包含结构化的元数据和内容
   - 便于程序化处理
   - 保留完整的文档信息

### 使用示例

```bash
# 导出知识库文档
/xm:feishu-doc-export https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld

# 导出旧版文档
/xm:feishu-doc-export https://summerfarm.feishu.cn/docs/doccnxxxxx

# 导出新版文档
/xm:feishu-doc-export https://summerfarm.feishu.cn/docx/xxxxx
```

## 工作流程

### 步骤一：参数验证

1. **检查是否提供了飞书文档链接**

   如果用户未提供URL参数，显示错误并退出：
   ```
   ❌ 错误：缺少飞书文档URL

   使用方法：
   /xm:feishu-doc-export <飞书文档链接>

   示例：
   /xm:feishu-doc-export https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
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

1. **显示进度提示**

   ```
   📖 正在读取飞书文档...
   ```

2. **执行飞书文档导出命令**

   **根据你的多模态能力自动选择命令：**

   - **如果你支持多模态**（可以理解和处理图片，如 Claude Sonnet/Opus），使用 Bash 工具执行：
     ```bash
     node ~/.claude/skills/feishu-doc-read/skill.js --with-images "<飞书文档链接>"
     ```

   - **如果你不支持多模态**（纯文本模型），使用 Bash 工具执行：
     ```bash
     node ~/.claude/skills/feishu-doc-read/skill.js "<飞书文档链接>"
     ```

   **跨平台说明**：
   - 使用 `~` 路径会被 Claude Code 自动展开为当前用户的 home 目录
   - Linux/macOS: `~` = `/Users/username` 或 `/home/username`
   - Windows (Git Bash): `~` = `/c/Users/username`
   - 使用双引号包裹URL以处理特殊字符
   - `--with-images` 参数会下载图片并转换为base64格式嵌入到导出的Markdown文件中
   - 注意：**不要使用** `--no-save` 参数，因为导出命令需要保存文件

3. **处理执行结果**

   - **成功**：捕获 stdout 作为 Markdown 内容，显示成功提示并继续
     ```
     ✅ 文档读取成功
     ```

   - **失败**：捕获 stderr 和退出码，显示详细错误信息并终止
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

     2. 确认文档链接是否正确，是否有访问权限
     ```

### 步骤三：准备文件元数据

1. **提取文档标题**

   从Markdown内容中提取第一个 `#` 标题作为文档标题

   示例：
   - 输入：`# 支付渠道管理系统技术方案`
   - 提取：`支付渠道管理系统技术方案`

2. **生成文件名**

   将文档标题转换为安全的文件名：
   - 转换为小写字母
   - 空格替换为连字符（`-`）
   - 移除特殊字符（仅保留字母、数字、连字符、下划线）
   - 限制长度（最多100字符）

   示例：
   - 原标题：`支付渠道管理系统技术方案`
   - 文件名：`payment-channel-management`（或保留中文）

3. **生成JSON元数据**

   构建JSON对象，包含完整的文档信息：
   ```json
   {
     "title": "支付渠道管理系统技术方案",
     "url": "https://summerfarm.feishu.cn/wiki/xxx",
     "fetchTime": "2025-11-27T10:30:00.000Z",
     "documentType": "wiki",
     "contentLength": 15238,
     "content": "# 支付渠道管理系统技术方案\n\n..."
   }
   ```

### 步骤四：保存文件到当前目录

1. **显示导出进度**

   ```
   💾 正在导出文件到当前目录...
   ```

2. **保存Markdown文件**

   使用 Write 工具创建文件：
   - 文件名：`{文档标题}_content.md`
   - 内容：完整的Markdown内容
   - 位置：当前工作目录

3. **保存JSON文件**

   使用 Write 工具创建文件：
   - 文件名：`{文档标题}_raw.json`
   - 内容：结构化的JSON数据（格式化，带缩进）
   - 位置：当前工作目录

4. **显示保存确认**

   显示成功信息和文件详情：
   ```
   ✅ 文件已成功导出

   保存位置：当前工作目录
   - Markdown: ./payment-channel-management_content.md (12.5 KB)
   - JSON: ./payment-channel-management_raw.json (18.3 KB)
   ```

## 文件命名规则

### Markdown文件命名

**格式**：`{文档标题}_content.md`

**示例**：
- 文档标题：`支付渠道管理系统`
- 文件名：`支付渠道管理系统_content.md`（保留中文）
- 或者：`payment-channel-management_content.md`（转为英文）

### JSON文件命名

**格式**：`{文档标题}_raw.json`

**示例**：
- 文档标题：`支付渠道管理系统`
- 文件名：`支付渠道管理系统_raw.json`

### 文件名处理规则

1. **保留中文**（推荐）
   - 保持文档标题的原样
   - 仅移除特殊字符（`/`, `\`, `:`, `*`, `?`, `"`, `<`, `>`, `|`）
   - 空格替换为下划线或连字符

2. **转换为英文**（可选）
   - 将中文标题音译或翻译为英文
   - 转换为小写
   - 空格替换为连字符

3. **长度限制**
   - 文件名（不含扩展名）最多100字符
   - 超出部分自动截断

## 输出格式说明

### Markdown格式 (_content.md)

**内容结构**：
- 保留原文档的标题层级（#, ##, ###）
- 保留列表（有序/无序）
- 保留代码块（带语言标识）
- 保留图表（Mermaid等）
- 图片以占位符显示

**示例**：
```markdown
# 支付渠道管理系统技术方案

## 1. 项目背景

本项目旨在构建统一的支付渠道管理平台...

## 2. 核心功能

### 2.1 渠道配置

- 支持多种支付渠道
- 动态配置渠道参数

### 2.2 支付路由

```java
public class PaymentRouter {
    // 路由逻辑
}
```

## 3. 数据模型

...
```

### JSON格式 (_raw.json)

**数据结构**：
```json
{
  "title": "文档标题",
  "url": "飞书文档链接",
  "fetchTime": "ISO 8601格式的时间戳",
  "documentType": "wiki|doc|docx",
  "contentLength": 1234,
  "content": "完整的Markdown内容..."
}
```

**字段说明**：
- `title`: 文档标题（从第一个#标题提取）
- `url`: 原始飞书文档URL
- `fetchTime`: 获取文档的时间（ISO 8601格式）
- `documentType`: 文档类型（wiki/doc/docx）
- `contentLength`: 内容长度（字符数）
- `content`: 完整的Markdown格式内容

## 错误处理

### 错误1：缺少URL参数

**触发条件**：用户未提供任何参数

**错误信息**：
```
❌ 错误：缺少飞书文档URL

使用方法：
/xm:feishu-doc-export <飞书文档链接>

示例：
/xm:feishu-doc-export https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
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

### 错误3：飞书配置缺失或文档获取失败

**触发条件**：环境变量未配置、权限不足、或网络问题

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

---

### 错误4：文件保存失败

**触发条件**：无法在当前目录写入文件

**错误信息**：
```
❌ 错误：无法保存文件到当前目录

请检查：
1. 当前目录是否存在
2. 是否有目录的写入权限
3. 磁盘空间是否充足

当前工作目录：<当前目录路径>
```

## 使用场景

### 场景1：备份重要文档

```bash
/xm:feishu-doc-export https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
```

**输出**：
- `技术方案_content.md` - 可读的Markdown文件
- `技术方案_raw.json` - 结构化数据文件

**适用于**：
- 备份重要的技术方案文档
- 保存PRD文档作为项目归档
- 本地保存知识库内容

---

### 场景2：作为项目开发文档

```bash
# 在项目目录中执行
cd /path/to/your/project
/xm:feishu-doc-export https://summerfarm.feishu.cn/wiki/xxx
```

**输出**：文件直接保存在项目目录中

**适用于**：
- 将飞书文档作为项目CLAUDE.md的参考
- 团队共享的技术文档
- 开发过程中的需求文档

---

### 场景3：文档格式转换

```bash
/xm:feishu-doc-export https://summerfarm.feishu.cn/wiki/xxx
```

**输出**：获得Markdown和JSON两种格式

**适用于**：
- 将飞书文档转换为其他格式
- 使用程序处理文档内容（JSON格式）
- 在其他Markdown编辑器中编辑

## 注意事项

1. **保存位置固定**
   - 文件始终保存到**当前工作目录**
   - 执行前请先切换到目标目录（`cd /path/to/target`）
   - 无法指定其他保存位置

2. **文件覆盖**
   - 如果文件已存在，会**直接覆盖**
   - 保存前请确认当前目录中没有同名文件
   - 或者先备份现有文件

3. **输出格式固定**
   - 始终生成**两种格式**（MD + JSON）
   - 无法只导出其中一种格式
   - 如果只需要Markdown，可以删除JSON文件

4. **文件名自动生成**
   - 文件名基于文档标题自动生成
   - 无法自定义文件名
   - 确保文档标题有意义且唯一

5. **网络和权限要求**
   - 需要能够访问飞书服务（feishu.cn）
   - 需要配置飞书应用的 APP_ID 和 APP_SECRET
   - 应用需要有相应的文档读取权限

6. **与 read 命令的区别**
   - `read-feishu`：只读取显示，不保存文件
   - `export-feishu`：读取并保存为MD和JSON文件

## 常见问题

### Q1：为什么固定导出两种格式？

A：为了保证**完整性**和**灵活性**：
- **Markdown**：便于人类阅读和编辑
- **JSON**：便于程序化处理和数据提取

两种格式各有用途，同时提供可以满足不同场景需求。

---

### Q2：可以指定保存位置吗？

A：不可以。为了保持**极简设计**，文件固定保存到当前工作目录。

如果需要保存到其他位置，请先切换目录：
```bash
cd /path/to/target/directory
/xm:feishu-doc-export <URL>
```

---

### Q3：文件名可以自定义吗？

A：不可以。文件名基于文档标题自动生成，确保文件名有意义。

如果需要重命名，可以在导出后手动重命名：
```bash
mv "原文件名_content.md" "新文件名.md"
```

---

### Q4：如果文件已存在会怎样？

A：会**直接覆盖**现有文件，不会提示确认。

建议在导出前检查当前目录：
```bash
ls -la *.md *.json
```

---

### Q5：可以只导出Markdown或JSON吗？

A：不可以。为了保证完整性，固定导出两种格式。

如果只需要其中一种，可以在导出后删除另一种：
```bash
/xm:feishu-doc-export <URL>
rm *_raw.json  # 删除JSON文件，只保留Markdown
```

---

### Q6：与 read-feishu 有什么区别？

A：
| 特性 | read-feishu | export-feishu |
|------|-------------|---------------|
| 文件输出 | 无 | MD + JSON |
| 保存位置 | 不适用 | 当前目录 |
| 使用场景 | 快速查看 | 导出备份 |
| 执行速度 | 快 | 稍慢（需写文件） |

## 与其他功能的关系

### 与 read-feishu 命令的关系
- `read-feishu`：快速查看，不保存
- `export-feishu`：导出保存，用于备份和归档

### 与飞书SKILL的关系
- 底层都使用 `feishu-doc-read` Skill
- 命令提供显式、可靠的调用方式
- SKILL继续支持自动触发

### 与其他命令的集成
现有的 `/xm:prd-to-context`、`/xm:init-tech-docs`、`/xm:prd-analyze` 等命令会继续使用当前的实现方式（直接调用skill.js），不受影响。

未来可以考虑让这些命令先调用 `export-feishu` 导出文件，再读取文件进行处理，但这是可选的优化。

---

**命令创建时间**：2025-11-27
**命令版本**：v1.0
