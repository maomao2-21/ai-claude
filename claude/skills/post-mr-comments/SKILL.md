---
name: post-mr-comments
description: 向云效合并请求自动发表代码审查评论，支持行内评论和全局评论。
allowed-tools: [Bash]
---

# 云效 MR 评论发表工具

## 功能描述

此 Skill 可以向阿里云效（CodeUp）合并请求自动发表评论，支持：

- **行内评论** - 针对特定文件和代码行的精准评论
- **全局评论** - 针对整个合并请求的总体评价

## 使用方法

### 环境变量配置

**云效访问令牌（必需）**

- 可以从云效的用户的环境变量 YUNXIAO_TOKEN 中获取，如果没有，则使用默认的 YUNXIAO_TOKEN

---

## ⭐ 推荐调用方式（使用文件）

> **为什么推荐？** 使用 `--file` 方式可以避免命令行长度限制、特殊字符转义问题，是最稳妥的调用方式。

**AI 应该始终优先使用此方式：**

1. 先将评论内容写入临时文件（如 `./code_review/mr_comment.md`）
2. 然后使用 `--file` 参数引用该文件

### 全局评论（推荐）

```bash
# 第一步：将评论内容写入临时文件
cat > ./code_review/mr_comment.md << 'EOF'
## 代码审查结果

✅ **建议通过**

代码质量良好，逻辑清晰。
EOF

# 第二步：使用文件发表评论
bash ~/.claude/skills/post-mr-comments/post_comment.sh \
  --file ./code_review/mr_comment.md \
  --mr "https://codeup.aliyun.com/org/repo/change/123/diffs"
```

### 行内评论（推荐）

```bash
# 写入评论内容
echo "建议提取为常量，避免魔法数字" > ./code_review/inline_comment.md

# 发表行内评论
bash ~/.claude/skills/post-mr-comments/post_comment.sh \
  --file ./code_review/inline_comment.md \
  --mr "https://codeup.aliyun.com/org/repo/change/123/diffs" \
  --path "src/main/java/UserService.java" \
  --line 45
```

> **默认行为**：发表 GLOBAL_COMMENT 全局评论时，脚本会**自动解决所有未解决的旧评论**，保持评论区整洁。无需显式调用任何参数。

---

## 参数说明

| 参数            | 说明                                            | 是否必需         |
| --------------- | ----------------------------------------------- | ---------------- |
| `--file`        | 评论内容文件路径                                | ✅ 推荐          |
| `--mr`          | 云效合并请求的完整 URL                          | ✅ 必需          |
| `--path`        | 目标文件相对路径（行内评论需要）                | 可选             |
| `--line`        | 代码行号（行内评论需要）                        | 可选             |
| `--type`        | 评论类型：`GLOBAL_COMMENT` 或 `INLINE_COMMENT`  | 可选（自动推断） |
| `--content`     | 直接传递评论内容（不推荐用于长内容）            | 可选             |
| `--no-resolve`  | 禁用自动解决旧评论（GLOBAL_COMMENT 默认会解决） | 可选             |
| `--resolve-all` | 强制解决旧评论（用于非 GLOBAL_COMMENT 场景）    | 可选             |
| `--resolved`    | 强制将评论标记为已解决（用于无问题的评审报告）  | 可选             |

---

## 兼容调用方式（位置参数）

> ⚠️ 仅保留向后兼容，**不推荐使用**。长内容可能导致命令行截断或转义问题。

### 行内评论

```bash
bash ~/.claude/skills/post-mr-comments/post_comment.sh <MR_URL> INLINE_COMMENT <FILE_PATH> <LINE_NUMBER> <CONTENT>
```

### 全局评论

```bash
bash ~/.claude/skills/post-mr-comments/post_comment.sh <MR_URL> GLOBAL_COMMENT "" "" <CONTENT>
```

---

## 注意事项

1. **优先使用 `--file` 方式** - 这是最稳妥的调用方式，可避免特殊字符问题
2. **临时文件管理** - 评论发表成功后可删除临时文件
3. **URL 格式** - 仅支持标准云效 CodeUp 的合并请求 URL
4. **文件路径** - 行内评论的文件路径必须是仓库内的相对路径
5. **行号有效性** - 行内评论的目标行号必须在 diff 范围内

---

## 发表 resolved 全局评论

当代码评审通过，没有发现阻断级或严重级问题时，可以使用 `--resolved` 参数发表一个标记为已解决的全局评论。

### 功能说明

- 强制将评论标记为 resolved 状态
- 表示代码评审通过，无需人工介入
- 通常与批量解决行内评论配合使用

### 使用方法

```bash
# 发表 resolved 全局评论
cat > ./code_review/mr_comment.md << 'EOF'
## 代码审查结果

✅ 代码质量良好，未发现阻断级或严重级问题

经过批判性审查，本次变更符合代码规范，建议通过。
EOF

bash ~/.claude/skills/post-mr-comments/post_comment.sh \
  --file ./code_review/mr_comment.md \
  --mr "https://codeup.aliyun.com/org/repo/change/123/diffs" \
  --resolved
```

### 使用场景

- 批判性审查后未发现阻断级或严重级问题
- 代码评审通过，希望自动标记为已解决
- 配合 `resolve_all_inline_comments.sh` 清理旧的行内评论

---

## 批量解决行内评论

当需要清理旧的行内评论时，可以使用 `resolve_all_inline_comments.sh` 脚本批量解决所有未解决的行内评论。

### 功能说明

- 列出指定 MR 中所有未解决的 `INLINE_COMMENT` 行内评论
- 将所有行内评论标记为已解决（resolved）
- 更新评论内容为：`请参考最新的评审内容-{yyyyMMdd HH:mm:ss}`

### 使用方法

```bash
bash ~/.claude/skills/post-mr-comments/resolve_all_inline_comments.sh \
  --mr "https://codeup.aliyun.com/org/repo/change/123/diffs"
```

### 使用场景

- 发表新的代码审查报告前，清理旧的行内评论
- 代码已更新，旧的行内评论不再适用
- 保持 MR 评论区整洁，避免过多未解决的评论

### 参数说明

| 参数       | 说明                       | 是否必需 |
| ---------- | -------------------------- | -------- |
| `--mr`     | 云效合并请求的完整 URL     | ✅ 必需  |
| `--help`   | 显示帮助信息               | 可选     |

---

## 故障排除

### 常见错误

- **"文件不存在"** - 检查 `--file` 指定的文件路径是否正确
- **"无法解析 URL"** - 检查 URL 格式是否为有效的云效 CodeUp 链接
- **"未设置 YUNXIAO_TOKEN"** - 脚本会使用默认值，无需设置环境变量
- **"未找到匹配的仓库"** - 检查 Token 权限和仓库访问权限
- **"评论发表失败"** - 检查网络连接和 API 响应内容
