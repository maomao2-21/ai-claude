# 飞书文档写入 Skill (Node.js版)

这是一个 Claude Code Skill，用于创建飞书文档并写入Markdown格式的内容。

**本版本使用 Node.js 实现**，完全依赖 Claude Code 内置的 Node.js 环境，无需用户额外安装。

## 功能特性

- ✅ 创建新的飞书文档（Docx格式）
- ✅ 将Markdown内容转换为飞书文档块
- ✅ 支持常见Markdown元素（标题、列表、代码块、引用等）
- ✅ 自动处理认证和API调用
- ✅ **零额外依赖**：完全依赖 Claude Code 内置环境
- ✅ **自动依赖管理**：首次运行自动安装 npm 依赖
- ✅ **跨平台兼容**：完全兼容 Windows、macOS、Linux

## 环境要求

- ✅ Claude Code（已内置 Node.js，无需额外安装）
- ✅ 飞书应用凭证（App ID 和 App Secret）

## 环境变量配置

无需配置环境变量，Skill 内置了公共飞书应用凭证。

### 如何获取飞书应用凭证

1. 访问 [飞书开放平台](https://open.feishu.cn/)
2. 创建企业自建应用
3. 在"凭证与基础信息"页面获取 `App ID` 和 `App Secret`
4. 在"权限管理"中添加以下权限：
   - `docx:document` - 创建和编辑文档

## 使用方法

### 在 Claude Code 中使用

通过自定义命令使用：

```
/xm:feishu-doc-write "文档主题描述"
```

或者使用自然语言：

```
帮我生成一个飞书文档，总结我们的讨论
```

Claude Code 会自动：
1. 分析对话历史
2. 生成Markdown内容
3. 调用此Skill创建文档
4. 返回文档链接

### 手动运行

你也可以直接在命令行中运行：

```bash
# 方式 1: 通过 run.sh（推荐）
cd ~/.claude/skills/write_to_feishu_doc
./run.sh --title "文档标题" --markdown "# Markdown内容"

# 方式 2: 直接运行 Node.js
cd ~/.claude/skills/write_to_feishu_doc
node skill.js --title "文档标题" --markdown "# Markdown内容"

# 方式 3: 从文件读取内容
node skill.js --title "技术文档" --markdown "$(cat document.md)"
```

### 首次运行

首次运行时，脚本会自动安装 npm 依赖（axios），您会看到：

```
📦 首次运行，正在安装依赖...
✅ 依赖安装完成
```

## 输出结果

Skill 会输出JSON格式的结果到stdout：

**成功时**：
```json
{
  "success": true,
  "documentId": "doxcn...",
  "documentUrl": "https://summerfarm.feishu.cn/docx/...",
  "title": "文档标题"
}
```

**失败时**：
```json
{
  "success": false,
  "error": "错误信息"
}
```

进度信息会输出到stderr，不影响JSON结果的解析。

## 支持的Markdown元素

- ✅ 标题（一级~三级）: `# H1`, `## H2`, `### H3`
- ✅ 文本段落
- ✅ 无序列表: `- 项目`
- ✅ 有序列表: `1. 项目`
- ✅ 代码块: ` ```language\ncode\n``` `
- ✅ 行内代码: `` `code` ``
- ✅ 引用: `> 引用文本`
- ✅ 分隔线: `---`

**当前不支持**：
- ❌ 图片（需要可访问的URL，将在后续版本支持）
- ❌ 表格（将在后续版本支持）
- ❌ 复杂的行内格式（粗体、斜体等，将在后续版本支持）

## 工作原理

```
1. 接收标题和Markdown内容
   ↓
2. 获取 tenant_access_token（飞书 API 认证）
   ↓
3. 调用飞书 API 创建空文档
   ↓
4. 解析Markdown并转换为飞书 blocks
   ↓
5. 批量写入 blocks 到文档
   ↓
6. 返回文档ID和访问链接
```

## 技术实现

- **语言**: Node.js
- **依赖**: axios (^1.6.0) - HTTP客户端
- **API**: 飞书开放平台API v1
- **认证**: tenant_access_token
- **文档格式**: Docx（新版文档）

## 故障排查

### 1. 提示"未找到 Node.js"

这种情况不应该发生（Claude Code 需要 Node.js）。如果出现：
- 确认 Claude Code 是否正常安装
- 检查 `node` 命令是否在系统 PATH 中

### 2. 依赖安装失败

如果自动安装依赖失败：
```bash
cd ~/.claude/skills/write_to_feishu_doc
npm install
```

### 3. 创建文档失败

**错误**: "无法获取飞书访问令牌"
- 检查网络是否通畅
- 检查飞书应用配置是否正确

**错误**: "应用缺少文档写入权限"
- 访问 [飞书开放平台](https://open.feishu.cn/)
- 在应用的"权限管理"中添加 `docx:document` 权限

**错误**: "网络请求超时"
- 检查网络连接
- 如果在企业网络环境，配置 npm 代理

### 4. Markdown转换问题

如果某些Markdown元素显示不正常：
- 检查Markdown语法是否正确
- 查看本文档的"支持的Markdown元素"部分
- 复杂格式可能需要简化

## 文件结构

```
write_to_feishu_doc/
├── SKILL.md          # Skill 配置和说明文件
├── package.json      # npm 依赖配置
├── skill.js          # 核心实现脚本 (Node.js)
├── run.sh            # 包装脚本（自动安装依赖 + 运行）
├── README.md         # 本文件
└── examples.md       # 使用示例
```

## 限制

- 文档默认创建在用户个人空间
- 不支持指定文件夹或知识库位置
- 不支持修改已有文档
- 图片和表格支持有限

## 后续计划

- [ ] 支持更多Markdown元素（表格、图片等）
- [ ] 支持指定文档位置（文件夹、知识库）
- [ ] 支持更新已有文档
- [ ] 支持自定义样式和格式

## 相关资源

- [飞书开放平台文档](https://open.feishu.cn/document/)
- [飞书文档API](https://open.feishu.cn/document/server-docs/docs/docs/docx-v1/document/create)
- [飞书Blocks数据结构](https://open.feishu.cn/document/ukTMukTMukTM/uUDN04SN0QjL1QDN/document-docx/docx-v1/data-structure/block)
- [Claude Code 文档](https://claude.com/claude-code)

## 许可证

MIT

## 更新日志

### v1.0.0 (2025-11-28)
- 🎉 初始版本发布
- ✅ 支持创建Docx文档
- ✅ 支持基本Markdown元素
- ✅ 自动认证和API调用
- ✅ 跨平台兼容
