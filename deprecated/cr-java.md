---
allowed-tools: Skill(cr-java)
description: 对Java代码变更进行生产级代码审查，对比当前分支和master/main分支。支持输出到飞书文档或云效MR评论。
---

# Java 代码审查命令

此命令是 `cr-java` skill 的便捷入口，提供Java代码的生产级审查功能。

## 功能说明

- **自动环境准备**：获取最新的默认分支代码
- **全面代码审查**：基于9大评审标准进行深度分析
- **智能问题分级**：严重/高危/中等/轻微四级分类
- **双输出模式**：支持飞书文档或云效 MR 评论

## 输入参数

- **MR_URL** (可选): 云效合并请求链接
  - 格式: `https://codeup.aliyun.com/{orgId}/{namespace}/{repo}/change/{localId}`
  - **如果提供**：评审结果将发布为 MR 行内评论和总结评论
  - **如果不提供**：评审结果将上传到飞书文档（默认）

## 执行指令

### 模式A：输出到飞书文档（默认）

```
请执行 cr-java skill 对当前分支进行代码审查
```

### 模式B：输出到云效 MR 评论

```
请执行 cr-java skill 对当前分支进行代码审查，MR链接：https://codeup.aliyun.com/xxx/xxx/change/123
```

## 详细文档

完整的使用说明、评审标准、输出格式等请参考：
- [cr-java Skill 文档](../../skills/cr-java/SKILL.md)
- [cr-java README](../../skills/cr-java/README.md)

## 工作流程

1. 调用 `prepare-code-review-env` skill 准备环境
2. 对比当前分支与默认分支的代码差异
3. 基于9大评审标准进行分析
4. 生成详细的评审报告
5. **根据是否提供 MR_URL 决定输出方式：**
   - **无 MR_URL**：上传报告到飞书文档并返回链接
   - **有 MR_URL**：发布行内评论和总结评论到云效 MR

## 使用示例

### 基本用法（飞书文档）
```
/xm:cr-java
```

### 云效 MR 评论
```
/xm:cr-java MR链接：https://codeup.aliyun.com/6189f099041d450d2c253abc/tech/xianmu-ai/change/255
```

### 重点审查
```
用户："重点审查安全性和性能问题"
→ Skill 会优先关注安全性和性能相关的问题
```

## 注意事项

1. **执行位置**：必须在Git项目目录中执行
2. **网络依赖**：需要网络连接拉取代码和上传飞书/云效
3. **飞书授权**：使用飞书模式时，首次使用会自动引导授权
4. **云效令牌**：使用 MR 评论模式时，需要配置 `YUNXIAO_TOKEN` 环境变量
5. **AI局限性**：建议对严重和高危问题进行人工复审

---

**技术实现**：本命令通过调用 `cr-java` skill 来执行所有审查逻辑，只需维护一套代码。
