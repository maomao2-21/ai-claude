---
name: xm-xmind-reader
description: Use when user provides XMind file path or asks to read/parse/convert XMind mind maps. Triggered by XMind file paths (.xmind extension) or phrases like "读取XMind", "解析思维导图", "XMind转Markdown"
allowed-tools: Bash(python3:*), Read(*), Write(*)
argument-hint: "XMind文件路径"
---

## Overview

将 XMind 思维导图文件解析为 Markdown 格式，便于在文本环境中查看和处理。核心原理：XMind 文件是 ZIP 压缩包，包含 JSON 格式的内容数据。

## When to Use

- 用户提供 XMind 文件路径（.xmind 扩展名）
- 需要查看 XMind 思维导图内容
- 需要将 XMind 转换为 Markdown 格式
- 需要提取 XMind 中的文本信息用于分析

**不适用场景：**
- 编辑或修改 XMind 文件（只读功能）
- 处理其他格式的思维导图（FreeMind, MindManager 等）
- 需要保留样式、颜色、图标等视觉元素

## 工作流程

1. **验证文件**：检查 XMind 文件是否存在
2. **解析内容**：使用 Python 脚本解析 XMind 文件
3. **输出结果**：
   - 直接输出到终端（用于快速查看）
   - 保存为 Markdown 文件（用于后续处理）
4. **确认输出**：询问用户是否需要保存为文件

## 使用示例

```bash
# 解析并输出到终端
python3 claude/skills/xm-xmind-reader/xmind_parser.py "/path/to/file.xmind"

# 保存为Markdown文件
python3 claude/skills/xm-xmind-reader/xmind_parser.py "/path/to/file.xmind" > output.md
```

## 输出格式

```markdown
# 文件名

> 来源: file.xmind

## 根主题

  - 子主题1
    - 子主题1.1
    - 子主题1.2
  - 子主题2
    - 子主题2.1
```

## Common Mistakes

| 错误 | 后果 | 修复方法 |
|------|------|----------|
| 文件路径包含空格未加引号 | 解析失败 | 使用引号包裹路径 |
| 直接读取 .xmind 文件 | 看到乱码 | 必须使用解析脚本 |
| 假设所有 XMind 版本格式相同 | 旧版本可能失败 | 当前支持 XMind 8+ (content.json格式) |

## 技术细节

**XMind 文件结构：**
- ZIP 压缩包格式
- `content.json`: 主要内容（JSON格式）
- `metadata.json`: 元数据
- `Thumbnails/`: 缩略图

**解析逻辑：**
1. 解压 ZIP 文件
2. 读取 `content.json`
3. 递归遍历主题树
4. 转换为 Markdown 层级结构

## 实现文件

- `xmind_parser.py`: Python 解析脚本（可独立使用）
