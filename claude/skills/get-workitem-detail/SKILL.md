---
name: get-workitem-detail
description: 获取云效工作项详情（标题、描述、状态、负责人等），支持所有类型工作项
allowed-tools: [Bash, Read]
---

# 云效工作项定位工具

## 功能描述

此Skill是一个**通用的云效工作项信息获取工具**：

- 支持解析云效工作项链接，自动提取workitemId
- 调用云效API获取工作项详情（标题、描述、状态、负责人等）
- 提取所有可用字段：TraceID、优先级、严重程度等
- 输出标准JSON格式，便于后续处理
- 支持所有类型的工作项：Bug（缺陷）、需求、任务等

**设计理念**：
- 本技能只负责**获取和输出工作项信息**
- 不对字段的存在性做强制要求（如 TraceID 可能为空）
- 使用方根据自己的场景决定需要哪些字段

## 使用方式

### 命令格式

**基本查询**：

```bash
bash ~/.claude/skills/get-workitem-detail/scripts/get_workitem_detail.sh <workitem_url>
```

**直接使用workitemId**：

```bash
bash ~/.claude/skills/get-workitem-detail/scripts/get_workitem_detail.sh <workitem_id>
```

### 参数说明

| 参数 | 必填 | 说明 |
| --- | --- | --- |
| `workitem_url` 或 `workitem_id` | 是 | 云效工作项链接或workitemId |

### 工作项链接格式

支持两种格式：
1. 完整URL：`https://devops.aliyun.com/projex/project/{projectId}/bug#...&openWorkitemIdentifier={workitemId}`
2. 直接workitemId：`16c2bd4b37c1bc685fcd81f483`

## 使用示例

### 示例 1：使用完整工作项链接

```
用户：帮我查看这个工作项的详情：https://devops.aliyun.com/projex/project/a41d2acc436b9755f11b79d3d4/bug#viewIdentifier=1dedc5afd44979211cad516f&openWorkitemIdentifier=16c2bd4b37c1bc685fcd81f483

执行步骤：
1. 调用：bash ~/.claude/skills/get-workitem-detail/scripts/get_workitem_detail.sh "https://devops.aliyun.com/projex/project/a41d2acc436b9755f11b79d3d4/bug#viewIdentifier=1dedc5afd44979211cad516f&openWorkitemIdentifier=16c2bd4b37c1bc685fcd81f483"
2. 返回JSON格式的工作项详情
3. 自动提取TraceID（如果有）
```

### 示例 2：使用workitemId

```
用户：查询workitem 16c2bd4b37c1bc685fcd81f483

执行步骤：
1. 调用：bash ~/.claude/skills/get-workitem-detail/scripts/get_workitem_detail.sh 16c2bd4b37c1bc685fcd81f483
2. 返回工作项详情和TraceID
```

### 示例 3：结合SLS日志分析

```
用户：帮我分析这个bug：<workitem_url>

执行步骤：
1. 先调用get-workitem-detail获取工作项详情
2. 提取TraceID
3. 调用sls-log查询日志
4. 分析问题根本原因
```

## 输出说明

### JSON输出格式

```json
{
  "id": "16c2bd4b37c1bc685fcd81f483",
  "serialNumber": "QTING-11779",
  "subject": "【组合支付方式配置】手续费关闭状态，编辑组合支付方式，保存失败",
  "categoryId": "Bug",
  "workitemType": "缺陷",
  "description": "缺陷描述或图片：...\n操作单号：\ntraceId：ea1a4001e417651768057332332d0008\n...",
  "status": "已取消",
  "assignedTo": "缪庆军",
  "verifier": "肖倩文",
  "creator": "肖倩文",
  "modifier": "肖倩文",
  "createTime": "2026-01-04 15:47:23",
  "modifiedTime": "2026-01-04 15:58:57",
  "labels": "业务需求",
  "sprint": "",
  "priority": "中",
  "severity": "3-一般",
  "traceId": "ea1a4001e417651768057332332d0008",
  "url": "https://devops.aliyun.com/projex/project/a41d2acc436b9755f11b79d3d4/bug#openWorkitemIdentifier=16c2bd4b37c1bc685fcd81f483"
}
```

### 关键字段说明

| 字段 | 说明 | 可能为空 |
|-----|------|----------|
| `id` | 工作项ID（workitemId） | ❌ |
| `serialNumber` | 工作项编号（如QTING-11779） | ❌ |
| `subject` | 工作项标题 | ❌ |
| `categoryId` | 工作项类别（Bug/Req/Task等） | ❌ |
| `workitemType` | 工作项类型名称（缺陷/需求/任务等） | ❌ |
| `description` | 工作项描述（纯文本，已去除HTML标签） | ✅ |
| `status` | 工作项状态（处理中、已修复、已取消等） | ❌ |
| `assignedTo` | 负责人 | ✅ |
| `verifier` | 验证者 | ✅ |
| `creator` | 创建人 | ❌ |
| `modifier` | 最后修改人 | ❌ |
| `createTime` | 创建时间（格式：YYYY-MM-DD HH:MM:SS） | ❌ |
| `modifiedTime` | 最后修改时间（格式：YYYY-MM-DD HH:MM:SS） | ❌ |
| `labels` | 标签（多个标签用逗号分隔） | ✅ |
| `sprint` | 所属迭代 | ✅ |
| `priority` | 优先级（中、高、低） | ✅ |
| `severity` | 严重程度（1-严重、2-较严重、3-一般） | ✅ |
| `traceId` | TraceID（如果有），从描述/标题中提取 | ✅ |
| `url` | 工作项链接 | ❌ |

## TraceID提取策略

此Skill会尝试从工作项中提取TraceID（如果存在）：

### 策略1：正则匹配32位十六进制（最常见）
识别形如 `ea1a4001e417651768057332332d0008` 的32位十六进制字符串

### 策略2：关键词匹配
识别 `traceId：xxx`、`traceID: xxx`、`trace_id: xxx` 等格式

### 策略3：从标题提取
如果描述中没有，尝试从工作项标题中提取

### 策略4：返回空字符串
如果所有策略都未找到，traceId字段为空字符串（这是正常的）

**重要说明**：
- TraceID **仅从描述和标题文本**中提取，不依赖自定义字段
- **并非所有工作项都有 TraceID**（如任务、需求等可能没有）
- 使用方应根据自己的场景判断是否需要 TraceID
- 本技能不会因为找不到 TraceID 而报错或警告

## 环境要求

- bash shell
- curl命令
- jq命令（JSON解析）

**依赖管理**：
- 无需虚拟环境
- 使用系统自带工具
- 首次运行无额外开销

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

1. **务必通过脚本运行**：通过 get_workitem_detail.sh 运行是唯一正确的使用方式
2. **URL格式支持**：支持完整URL或直接workitemId
3. **字段可选性**：部分字段（如 TraceID、severity 等）可能为空，这是正常的
4. **网络要求**：需要访问云效API（`openapi-rdc.aliyuncs.com`）
5. **JSON输出**：所有输出为标准JSON格式，便于解析
6. **错误处理**：API调用失败会返回明确的错误信息
7. **通用性**：支持所有类型的工作项（Bug、需求、任务等）
8. **使用方责任**：使用方应根据自己的场景判断需要哪些字段（如 bugfix-yunxiao 需要 TraceID）

## 错误处理

| 错误 | 原因 | 解决方案 |
|-----|------|---------|
| URL解析失败 | URL格式不正确 | 检查URL是否包含`openWorkitemIdentifier`参数 |
| API调用失败 | 网络问题或Token无效 | 1. 检查网络<br>2. 设置环境变量YUNXIAO_TOKEN |
| JSON解析失败 | API返回格式异常 | 查看原始响应，联系维护人员 |
| 字段为空 | 工作项中不包含该字段 | 正常情况，使用方应判断字段是否存在 |

## 与其他Skill集成

此Skill常与以下Skills配合使用：

- **sls-log**: 使用提取的TraceID查询日志
- **mysql-executor**: 使用提取的操作单号查询数据库
- **post-workitem-comment**: 将分析结果回写到工作项评论

## 相关文档

- [bugfix-yunxiao命令](/claude/commands/xm/bugfix-yunxiao.md)
- [sls-log Skill](/claude/skills/sls-log/SKILL.md)
- [云效开放平台文档](https://help.aliyun.com/document_detail/168732.html)
