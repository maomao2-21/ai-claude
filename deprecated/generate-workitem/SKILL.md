---
name: generate-workitem
description: 批量创建云效工作项，AI解析排期后自动创建子工作项
allowed-tools: [Bash, Read]
---

# 云效工作项批量创建

## 功能描述

AI辅助批量创建云效子任务：
- 读取父工作项的需求排期（支持任意格式）
- 自动解析并生成任务列表
- 批量创建子工作项并关联到父需求

## 使用方式

**推荐方式（AI辅助）**：

```
用户：帮我从这个需求创建子任务：<云效链接>
AI：[自动解析并创建]
```

**直接调用**：

```bash
# 从stdin输入
echo '[...]' | bash ~/.claude/skills/generate-workitem/scripts/run.sh <parent_id> -

# 从文件输入
bash ~/.claude/skills/generate-workitem/scripts/run.sh <parent_id> tasks.json
```

## 参数说明

### JSON格式

```json
[
  {
    "taskName": "后端开发",
    "assignee": "缪庆军",
    "startDate": "01.13",
    "endDate": "01.14",
    "description": "可选描述"
  }
]
```

### 字段说明

| 字段 | 必填 | 说明 |
|-----|------|------|
| taskName | 是 | 任务名称（会自动添加父需求前缀） |
| assignee | 否 | 负责人姓名（需与云效完全一致） |
| startDate | 否 | 开始日期（MM.DD 或 YYYY-MM-DD） |
| endDate | 否 | 结束日期 |
| description | 否 | 任务描述 |

## 使用示例

### 示例1：AI辅助（推荐）

```
用户：帮我从 bd449aa9ef60e31632f0933ef4 创建子任务

AI：我已读取描述，发现以下排期：
   - 后端开发：01.13-01.14 @缪庆军
   - 前端开发：01.13-01.14 @黄少杰
   
   是否确认创建？

用户：确认

AI：✅ 成功创建2个任务！
```

### 示例2：直接调用

```bash
echo '[{"taskName":"后端开发","assignee":"缪庆军","startDate":"01.13","endDate":"01.14"}]' | \
  bash ~/.claude/skills/generate-workitem/scripts/run.sh bd449aa9ef60e31632f0933ef4 -
```

## 自动设置

脚本会自动处理以下内容：

| 项目 | 说明 |
|-----|------|
| 任务名称 | 自动添加父需求前缀（如"需求A - 后端开发"） |
| 计划时间 | 从startDate/endDate自动转换 |
| 预计工时 | 默认100小时 |
| 负责人 | 根据姓名自动匹配userId |
| 描述 | 添加自动创建标识和时间戳 |

## 注意事项

1. **人员匹配**：负责人姓名必须与云效成员列表完全一致
2. **成员缓存**：使用本地 `members.json`，如需更新见 README.md
3. **日期格式**：支持 `MM.DD` 和 `YYYY-MM-DD` 两种格式
4. **环境变量**：可设置 `YUNXIAO_TOKEN` 环境变量

## 错误处理

| 错误 | 解决方案 |
|-----|---------|
| 未找到用户 | 检查姓名拼写，确保在云效项目中 |
| 日期解析失败 | 使用 MM.DD 或 YYYY-MM-DD 格式 |
| 缺少成员缓存 | 重新获取成员列表（见 README.md） |
