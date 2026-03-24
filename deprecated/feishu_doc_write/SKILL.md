---
description: "创建飞书文档并写入Markdown内容"
---

# 飞书文档写入 Skill

此Skill用于创建飞书文档并写入Markdown格式的内容。

## 功能特性

- 创建新的飞书文档（Docx格式）
- 将Markdown内容转换为飞书文档块
- 自动处理认证和API调用
- 支持常见的Markdown元素（标题、列表、代码块、引用等）

## 使用场景

1. **AI自动生成文档**：Claude根据对话历史生成Markdown内容并创建飞书文档
2. **内容转换**：将本地Markdown文件转换为飞书文档
3. **工作流集成**：在自动化流程中创建文档记录

## 环境配置

无需配置环境变量，Skill 内置了公共飞书应用凭证。

## API权限要求

飞书应用需要以下权限：
- `docx:document` - 创建和编辑文档

## 命令行使用

```bash
# 基本使用
node skill.js --title "文档标题" --markdown "# Markdown内容"

# 从文件读取内容
node skill.js --title "技术文档" --markdown "$(cat document.md)"

# 使用包装脚本（自动安装依赖）
./run.sh --title "文档标题" --markdown "# Markdown内容"
```

## 输出格式

成功时输出JSON到stdout：
```json
{
  "success": true,
  "documentId": "doxcn...",
  "documentUrl": "https://summerfarm.feishu.cn/docx/...",
  "title": "文档标题"
}
```

失败时输出：
```json
{
  "success": false,
  "error": "错误信息"
}
```

## 支持的Markdown元素

- **标题**: `# H1`, `## H2`, `### H3`
- **段落**: 普通文本
- **列表**:
  - 无序列表: `- 项目`
  - 有序列表: `1. 项目`
- **代码块**: ` ```language ... ``` `
- **行内代码**: `` `code` ``
- **引用**: `> 引用文本`
- **分隔线**: `---`

## 限制

- 文档默认创建在用户个人空间
- 不支持指定文件夹位置
- 图片需要使用可访问的URL
- 表格和复杂格式可能需要额外处理

## 技术实现

- 使用Node.js实现
- 依赖axios进行HTTP请求
- 调用飞书Open API创建文档和写入内容
- 手动解析Markdown并转换为飞书blocks

## 相关文档

- [飞书文档API](https://open.feishu.cn/document/server-docs/docs/docs/docx-v1/document/create)
- [飞书blocks结构](https://open.feishu.cn/document/ukTMukTMukTM/uUDN04SN0QjL1QDN/document-docx/docx-v1/data-structure/block)
