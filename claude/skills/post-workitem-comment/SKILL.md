---
name: post-workitem-comment
description: 向云效工作项发表评论，支持Markdown格式
allowed-tools: [Bash, Read]
---

# 云效工作项评论工具

## 功能描述

此Skill的核心能力是**向云效工作项发表评论**：

- 支持Markdown格式评论内容
- 可从文件读取评论内容
- 可直接指定评论文本
- 支持通过工作项链接或workitemId定位目标
- 自动调用云效API发表评论
- 适用于所有类型的工作项：Bug、需求、任务等

## 使用方式

### 命令格式

**从文件读取评论**：

```bash
bash ~/.claude/skills/post-workitem-comment/scripts/post_comment.sh --file <file_path> --workitem <workitem_url_or_id>
```

**直接指定评论内容**：

```bash
bash ~/.claude/skills/post-workitem-comment/scripts/post_comment.sh --content "评论内容" --workitem <workitem_url_or_id>
```

### 参数说明

| 参数 | 必填 | 说明 |
| --- | --- | --- |
| `--file` | 二选一 | 评论内容文件路径（Markdown格式） |
| `--content` | 二选一 | 直接指定评论内容 |
| `--workitem` | 是 | 工作项链接或workitemId |

## 使用示例

### 示例 1：从文件发表评论

```
# 1. 准备评论内容（Markdown格式）
cat > /tmp/fix_report.md <<'EOF'
# Bug修复报告

## 问题分析
该bug由空指针异常引起...

## 修复方案
已修改UserService.java:45行...

## 测试结果
✅ 单元测试通过
EOF

bash ~/.claude/skills/post-workitem-comment/scripts/post_comment.sh \
  --file /tmp/fix_report.md \
  --workitem 16c2bd4b37c1bc685fcd81f483
```

### 示例 2：直接指定评论内容

```
bash ~/.claude/skills/post-workitem-comment/scripts/post_comment.sh \
  --content "已修复该bug，commit: abc123" \
  --workitem "https://devops.aliyun.com/projex/project/.../bug#...&openWorkitemIdentifier=16c2bd4b37c1bc685fcd81f483"
```

### 示例 3：在bugfix工作流中使用

```
# 在修复bug后自动回写评论
1. 生成修复报告（Markdown）
2. 调用post-workitem-comment发表评论
3. 通知用户评论已发表
```

## 评论格式支持

### Markdown格式
评论内容支持完整的Markdown语法：

- 标题：`# 一级标题`、`## 二级标题`
- 列表：`- 列表项`、`1. 有序列表`
- 代码块：`` ```java ... ``` ``
- 粗体：`**粗体**`
- 斜体：`*斜体*`
- 链接：`[链接文本](URL)`
- 表格：`| 列1 | 列2 |`

### 示例评论模板

```markdown
# Bug #{serialNumber} 修复报告

## 一、Bug信息
- 标题：{title}
- TraceID：{traceId}
- 负责人：{assignedTo}

## 二、问题分析
### 根本原因
{root_cause}

### 日志分析
```
{log_excerpt}
```

## 三、修复方案
### 代码修改
- 文件：UserService.java:45
- 修改：添加空指针检查

### 修改内容
```java
if (user != null) {
    return user.getName();
}
```

## 四、测试验证
- ✅ 单元测试通过
- ✅ 代码覆盖率：85%

## 五、总结
该bug已修复并通过测试验证。

---
修复人：Claude Code AI
时间：2026-01-14 23:30:00
```

## 输出说明

### 成功输出
```
✅ 评论发表成功
评论ID: xxx
工作项 URL: https://devops.aliyun.com/projex/project/.../bug#...&openWorkitemIdentifier=xxx
```

### 错误输出
```
❌ 评论发表失败
错误信息: {error_message}
```

## 环境要求

- bash shell
- curl命令
- jq命令（JSON解析）

## API配置

### 固定配置
- organizationId: `6189f099041d450d2c253abc`
- Token: 优先使用环境变量 `YUNXIAO_TOKEN`，不存在时使用内置默认值
- API域名: `openapi-rdc.aliyuncs.com`

### 环境变量（推荐）
```bash
export YUNXIAO_TOKEN="your_custom_token"
```

如果不设置环境变量，将使用内置的默认Token。

## 注意事项

1. **评论格式**：推荐使用Markdown格式，渲染效果更好
2. **文件编码**：评论文件应使用UTF-8编码
3. **内容长度**：评论内容无严格长度限制，但建议保持简洁
4. **网络要求**：需要访问云效API
5. **权限要求**：Token需要有评论权限
6. **重试机制**：API调用失败会自动重试3次
7. **通用性**：支持所有类型的工作项（Bug、需求、任务等）

## 错误处理

| 错误 | 原因 | 解决方案 |
|-----|------|---------|
| 文件不存在 | --file指定的文件路径错误 | 检查文件路径 |
| 工作项 URL解析失败 | URL格式不正确 | 检查URL格式 |
| API调用失败 | 网络问题或Token无效 | 1. 检查网络<br>2. 设置环境变量YUNXIAO_TOKEN |
| JSON解析失败 | API返回格式异常 | 查看原始响应，联系维护人员 |

## 与其他Skill集成

此Skill常与以下Skills配合使用：

- **get-workitem-detail**: 获取工作项详情后发表评论
- **bugfix-yunxiao命令**: 修复完成后自动回写修复报告

## 最佳实践

1. **使用文件方式**：对于复杂的评论（包含代码、格式等），建议使用`--file`参数
2. **评论模板化**：建立标准的评论模板（如修复报告模板），提高一致性
3. **包含关键信息**：评论中应包含TraceID、修改文件、测试结果等关键信息
4. **添加时间戳**：方便后续追溯
5. **使用emoji**：适当使用emoji（如✅、❌、⚠️）提高可读性

## 相关文档

- [bugfix-yunxiao命令](/claude/commands/xm/bugfix-yunxiao.md)
- [get-workitem-detail Skill](/claude/skills/get-workitem-detail/SKILL.md)
- [云效开放平台文档](https://help.aliyun.com/document_detail/168732.html)
