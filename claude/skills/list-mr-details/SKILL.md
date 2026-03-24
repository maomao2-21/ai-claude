---
name: list-mr-details
description: 获取云效合并请求(MR)的详细信息，包括源分支、目标分支等关键信息。支持批量查询多个MR，并可调用 code-reviewer-java subagent 进行代码评审
allowed-tools: [Bash, Read, Task(code-reviewer-java)]
---

# 获取云效 MR 详情

此 Skill 用于获取云效合并请求(Merge Request)的详细信息，特别是源分支和目标分支信息。支持单个或多个 MR 链接批量查询。

## 输入参数

- **MR_URLS** (必需): 云效合并请求链接，多个链接用逗号分隔
  - 格式: `https://codeup.aliyun.com/{orgId}/{namespace}/{repo}/change/{localId}`
  - 单个示例: `https://codeup.aliyun.com/6189f099041d450d2c253abc/tech/xianmu-ai/change/255`
  - 多个示例: `url1,url2,url3`

## 使用方法

### 单个 MR

```bash
./scripts/get_mr_detail.sh "https://codeup.aliyun.com/6189f099041d450d2c253abc/tech/project/change/123"
```

### 多个 MR（逗号分隔）

```bash
./scripts/get_mr_detail.sh "https://codeup.aliyun.com/.../change/1116,https://codeup.aliyun.com/.../change/1113"
```

## 输出格式

### 单个 MR 输出（JSON 对象）

```json
{
  "url": "https://codeup.aliyun.com/.../change/255",
  "organizationId": "6189f099041d450d2c253abc",
  "repositoryId": "2369234",
  "localId": 255,
  "mrBizId": "bca90244c4b749e0b109df52ac0eb570",
  "title": "MR标题",
  "description": "MR描述",
  "status": "UNDER_REVIEW",
  "sourceBranch": "feature/new-feature",
  "targetBranch": "master",
  "sourceProjectId": "2369234",
  "targetProjectId": "2369234",
  "createTime": "2023-05-30T02:53:36Z",
  "updateTime": "2023-05-30T02:53:36Z",
  "webUrl": "xxx",
  "detailUrl": "xxx",
  "latestPatchset": {
    "commit_id": "1a072f5367c21f9de3464b8c0ee8546e47764d2d",
    "create_time": "2023-05-30T02:53:36Z",
    "patchset_name": "版本1"
  },
  "latestComment": {
    "author_name": "用户名",
    "comment_time": "2023-05-30T03:00:00+08:00",
    "content": "评论内容",
    "comment_type": "GLOBAL_COMMENT"
  }
}
```

### 多个 MR 输出（JSON 数组）

```json
[
  { "url": "...", "sourceBranch": "feature/a", "latestPatchset": {...}, "latestComment": {...}, ... },
  { "url": "...", "sourceBranch": "feature/b", "latestPatchset": {...}, "latestComment": {...}, ... }
]
```

## 关键字段说明

| 字段 | 说明 |
|-----|------|
| `sourceBranch` | 源分支（开发分支） |
| `targetBranch` | 目标分支（通常是 master/main） |
| `status` | MR状态：`UNDER_REVIEW`(审查中)、`MERGED`(已合并)、`CLOSED`(已关闭) |
| `localId` | MR局部ID，代码库内的序号 |
| `mrBizId` | MR唯一业务ID |
| `latestPatchset` | MR最新版本（用户最后一次提交），无版本时为 `null` |
| `latestComment` | MR最新评论（按时间排序的最后一条），无评论时为 `null` |

### 最新版本字段说明

| 字段 | 说明 |
|-----|------|
| `commit_id` | 提交的 commit ID |
| `create_time` | 版本创建时间 |
| `patchset_name` | 版本名称（如"版本1"、"版本2"） |

### 最新评论字段说明

| 字段 | 说明 |
|-----|------|
| `author_name` | 评论作者名称 |
| `comment_time` | 评论时间 |
| `content` | 评论内容 |
| `comment_type` | 评论类型：`GLOBAL_COMMENT`(全局评论)、`INLINE_COMMENT`(行内评论) |

## 环境变量

- **YUNXIAO_TOKEN** (可选): 云效个人访问令牌
  - 如未设置，将使用默认令牌
  - 获取方式：云效 → 个人设置 → 个人访问令牌

## 执行流程

1. 解析 MR URL，提取组织ID、项目路径和 MR ID
2. 搜索仓库获取 repositoryId
3. 调用云效 API 获取 MR 详情
4. 输出结构化的 JSON 结果

## 示例

### 单个 MR

```bash
./scripts/get_mr_detail.sh "https://codeup.aliyun.com/6189f099041d450d2c253abc/tech/project/change/123"
```

### 批量查询多个 MR

```bash
./scripts/get_mr_detail.sh "https://codeup.aliyun.com/6189f099041d450d2c253abc/tech/summerfarm-mall/change/1116,https://codeup.aliyun.com/6189f099041d450d2c253abc/tech/summerfarm-mall/change/1113"
```

## 特性

- **仓库 ID 缓存**：同一仓库的多个 MR 只会查询一次仓库 ID，提升性能
- **自动回退**：v4 API 失败时自动尝试 oapi/v1 API
- **默认 Token**：未设置环境变量时使用默认的 YUNXIAO_TOKEN

## 错误处理

- URL 解析失败：检查 URL 格式是否正确
- 仓库未找到：检查项目路径是否正确
- API 调用失败：检查 YUNXIAO_TOKEN 是否有效

---

## 配合 Subagent 进行代码评审

此 Skill 可与 `code-reviewer-java` subagent 配合使用，实现批量 MR 代码评审。

### 工作流程

```
1. 主 Agent 调用此 Skill 获取多个 MR 详情
2. 对每个 MR，启动 code-reviewer-java subagent 进行评审
3. Subagent 将评审结果写入 ./code_review/mr_{localId}_review.md
4. 主 Agent 收集所有评审结果，进行汇总发布
```

### 调用 Subagent 示例

获取 MR 详情后，为每个 MR 启动 subagent：

```
使用 Task 工具调用 code-reviewer-java subagent，传入以下信息：

请对以下 MR 进行代码评审：

MR信息：
- URL: {url}
- localId: {localId}
- 源分支: {sourceBranch}
- 目标分支: {targetBranch}
- 标题: {title}

请切换到源分支进行评审，并将结果写入 ./code_review/mr_{localId}_review.md
```

### Subagent 输出

每个 subagent 会生成独立的评审报告文件：

```
./code_review/
├── mr_1116_review.md
├── mr_1113_review.md
└── mr_1120_review.md
```

### 并行评审

对于多个 MR，可以并行启动多个 subagent 以提高效率：

```
# 并行启动多个 code-reviewer-java subagent
Task(code-reviewer-java) for MR #1116  ─┐
Task(code-reviewer-java) for MR #1113  ─┼─→ 收集结果 → 汇总发布
Task(code-reviewer-java) for MR #1120  ─┘
```
