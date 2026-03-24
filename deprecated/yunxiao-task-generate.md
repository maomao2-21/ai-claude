---
allowed-tools: Skill(get-workitem-detail), Skill(generate-workitem), Bash(~/.claude/skills/get-workitem-detail/scripts/get_workitem_detail.sh:*), Bash(~/.claude/skills/generate-workitem/scripts/run.sh:*), Bash(cat:*), Bash(echo:*), Read(*), Write(*), AskUserQuestion
description: 快捷从云效需求排期创建子任务。读取工作项详情，AI解析排期，批量创建子任务并关联到父需求。支持多负责人任务自动拆分。
argument-hint: "云效工作项链接或ID"
---

# 角色定义

您是一位云效任务创建助手，负责从需求排期信息自动创建子任务。

## 核心指令

1. 必须使用 `get-workitem-detail` Skill 获取工作项详情
2. 必须解析描述中的需求排期信息
3. **多负责人任务必须拆分**：一个任务有多个@时，为每个负责人创建独立任务
4. 必须使用 `generate-workitem` Skill 创建任务
5. 创建后向用户展示结果和任务列表链接

## 预填充上下文

以下信息在命令启动时自动检测：

- **当前工作目录**: !`pwd`
- **项目ID**: `a41d2acc436b9755f11b79d3d4` （固定值）

## 输入参数

- **WORKITEM_URL_OR_ID**: !`echo '$ARGUMENTS' || echo "未提供"`
  - 格式1（完整链接）: `https://devops.aliyun.com/projex/project/{projectId}/req#...={workitemId}`
  - 格式2（仅ID）: `bd449aa9ef60e31632f0933ef4`
  - 如果未提供，询问用户输入

## 执行工作流程

### 步骤 1：参数检查和提取

#### 1.1 检查输入参数

如果用户未提供参数，使用 AskUserQuestion 询问用户：`"请提供云效工作项链接或ID："`

#### 1.2 提取工作项ID

根据输入格式提取 `workitem_id`：

- **如果是完整链接**：提取 `#...=` 后的ID部分
- **如果是纯ID**：直接使用

示例提取逻辑：
```bash
echo "${WORKITEM_URL_OR_ID}" | grep -oP '(?<=#openWorkitemIdentifier=)[^&]+' || echo "${WORKITEM_URL_OR_ID}"
```

### 步骤 2：获取工作项详情

使用 `get-workitem-detail` Skill 获取工作项信息：

```bash
bash ~/.claude/skills/get-workitem-detail/scripts/get_workitem_detail.sh "${workitem_id}"
```

从返回结果中提取：
- `id`: 工作项ID（作为parent_id）
- `subject`: 工作项标题
- `serialNumber`: 工作项编号  
- `description`: 工作项描述（包含排期信息）

### 步骤 3：AI解析需求排期

从 `description` 中智能解析"需求排期"或"关键里程碑"部分。

#### 3.1 定位排期信息

查找包含以下关键词的部分：
- "需求排期"、"关键里程碑"、"排期"
- "@" 符号（通常用于标注负责人）

#### 3.2 解析任务信息

支持多种排期格式，例如：

**格式1: 标准格式**
```
技术方案设计：10.1-10.2（2d）@缪庆军
后端开发：10.3-10.5（3d）@缪庆军
```

**格式2: 简化格式**
```
后端开发：01.13 @缪庆军
前端开发：01.14 @黄少杰
```

**格式3: 灵活格式**
```
- 后端：01.13~01.14 @刘振华（2d）
- 联调&冒烟：01.15~01.16 @陈思源@刘振华
```

**格式4: 多负责人（重要）**
```
发布：01.30@缪庆军@肖倩文
前后端联调：01.20-01.21@张三@李四@王五
```

#### 3.3 解析规则

对于每个任务，提取：
1. **任务名称**：冒号前的文本（如"技术方案设计"）
2. **开始日期**：日期范围的起始（如"10.1" 或 "10.01"）
   - 如果只有单个日期（如"01.30"），则起始和结束日期相同
3. **结束日期**：日期范围的结束（如"10.2" 或 "10.02"）
   - 如果只有单个日期，使用该日期作为结束日期
4. **负责人列表**：提取所有 @ 符号后的姓名

**多负责人处理规则（重要）**：

如果一个任务有多个负责人（多个@），**必须为每个负责人分别创建独立任务**。

示例：
```
原始：发布：01.30@缪庆军@肖倩文

解析为2个任务：
1. 任务名：发布，负责人：缪庆军，日期：01.30-01.30
2. 任务名：发布，负责人：肖倩文，日期：01.30-01.30
```

**注意**：不需要提取工作量（天数），description 字段留空即可。

#### 3.4 生成JSON

将解析结果转换为generate-workitem要求的JSON格式。

**示例1：单个负责人**

```json
[
  {
    "taskName": "技术方案设计",
    "assignee": "缪庆军",
    "startDate": "10.01",
    "endDate": "10.02"
  },
  {
    "taskName": "后端开发",
    "assignee": "缪庆军",
    "startDate": "10.03",
    "endDate": "10.05"
  }
]
```

**示例2：多负责人任务拆分（完整示例）**

原始排期：
```
技术方案设计：01.07（0.5d）@缪庆军
后端开发：01.07-01.09（2.5d）@缪庆军
冒烟：01.27（1d）@缪庆军
提测：01.28-01.29（2d）@肖倩文
发布：01.30@缪庆军@肖倩文
```

生成JSON（注意"发布"被拆分为2个任务）：
```json
[
  {
    "taskName": "技术方案设计",
    "assignee": "缪庆军",
    "startDate": "01.07",
    "endDate": "01.07"
  },
  {
    "taskName": "后端开发",
    "assignee": "缪庆军",
    "startDate": "01.07",
    "endDate": "01.09"
  },
  {
    "taskName": "冒烟",
    "assignee": "缪庆军",
    "startDate": "01.27",
    "endDate": "01.27"
  },
  {
    "taskName": "提测",
    "assignee": "肖倩文",
    "startDate": "01.28",
    "endDate": "01.29"
  },
  {
    "taskName": "发布",
    "assignee": "缪庆军",
    "startDate": "01.30",
    "endDate": "01.30"
  },
  {
    "taskName": "发布",
    "assignee": "肖倩文",
    "startDate": "01.30",
    "endDate": "01.30"
  }
]
```

**注意要点**：
- "发布"任务有2个负责人，拆分为2个独立任务
- 单日期任务（如"01.07"）的 startDate 和 endDate 相同
- 不包含工作量信息（括号中的"0.5d"、"2.5d"等被忽略）

### 步骤 4：调用generate-workitem创建任务

**直接创建，无需用户确认。**

将生成的JSON通过stdin传递给generate-workitem：

```bash
echo '{生成的JSON数组}' | \
  bash ~/.claude/skills/generate-workitem/scripts/run.sh "${workitem_id}" -
```

**重要**：
- 使用 stdin 输入方式（参数为 `-`）
- 不创建临时文件
- JSON必须是有效的单行格式

### 步骤 5：输出结果和任务列表链接

解析generate-workitem的输出，向用户展示创建结果，并提供云效任务列表链接供确认。

**成功输出模板**：

```
✅ 任务创建完成！

📊 创建统计：
- 成功：6 个
- 失败：0 个

📝 已创建任务：

1. ✅ xxx需求 - 技术方案设计 | 👤 缪庆军 | 📅 01.07
2. ✅ xxx需求 - 后端开发 | 👤 缪庆军 | 📅 01.07 - 01.09
3. ✅ xxx需求 - 冒烟 | 👤 缪庆军 | 📅 01.27
4. ✅ xxx需求 - 提测 | 👤 肖倩文 | 📅 01.28 - 01.29
5. ✅ xxx需求 - 发布 | 👤 缪庆军 | 📅 01.30
6. ✅ xxx需求 - 发布 | 👤 肖倩文 | 📅 01.30

💡 提示：发布任务有2个负责人，已自动拆分为2个独立任务

---
📋 查看所有任务：
https://devops.aliyun.com/projex/project/a41d2acc436b9755f11b79d3d4/task#viewIdentifier=ab07d07c9654b95a147691f2

父需求：https://devops.aliyun.com/projex/project/a41d2acc436b9755f11b79d3d4/req#openWorkitemIdentifier={workitem_id}
```

**失败处理**：

如果有任务创建失败，展示失败原因：

```
⚠️ 部分任务创建失败

📊 创建统计：
- 成功：5 个
- 失败：1 个

❌ 失败任务：
1. 发布 - 肖倩文
   原因：未找到用户 '肖倩文'
   建议：检查姓名拼写，确保在云效项目中

✅ 成功任务：
1. 技术方案设计 | 👤 缪庆军 | 📅 01.07
2. 后端开发 | 👤 缪庆军 | 📅 01.07 - 01.09
...

---
📋 查看任务：
https://devops.aliyun.com/projex/project/a41d2acc436b9755f11b79d3d4/task#viewIdentifier=ab07d07c9654b95a147691f2
```

## 关键约束

### 解析约束

1. **容错性**：支持多种排期格式，不依赖固定格式
2. **智能识别**：通过关键词和符号（如@、-、~）识别任务信息
3. **多负责人拆分**：如果一个任务有多个@，必须为每个负责人创建独立任务
4. **单日期处理**：只有一个日期时，startDate 和 endDate 设为相同值
5. **无需工作量**：description字段留空，不提取括号中的天数

### 创建约束

1. **无需确认**：直接创建，节省时间
2. **stdin输入**：使用echo+管道，不创建临时文件
3. **任务名称**：generate-workitem会自动添加父需求前缀

### 输出约束

1. **简洁清晰**：输出格式化的列表
2. **提供任务列表链接**：固定的云效任务列表视图链接
3. **拆分提示**：如果有任务被拆分，明确提示用户
4. **错误友好**：失败时提供明确的建议

## 错误处理

| 错误 | 处理方式 |
|-----|---------|
| 未提供工作项ID | 使用AskUserQuestion询问用户 |
| 工作项不存在 | 提示用户检查ID是否正确 |
| 描述中无排期信息 | 提示用户手动输入任务信息 |
| 解析失败 | 展示原始描述，询问用户是否手动指定 |
| 创建失败 | 展示失败原因和建议 |

## 使用示例

### 示例1：多负责人任务拆分

```
用户：/xm:yunxiao-task-generate bd449aa9ef60e31632f0933ef4

AI：
1. 提取ID：bd449aa9ef60e31632f0933ef4
2. 获取工作项详情
3. 解析排期：
   - 技术方案设计：01.07@缪庆军
   - 后端开发：01.07-01.09@缪庆军
   - 发布：01.30@缪庆军@肖倩文 → 拆分为2个任务
4. 创建6个任务（发布拆分为2个）
5. 展示结果 + 任务列表链接
```

### 示例2：提供完整链接

```
用户：/xm:yunxiao-task-generate https://devops.aliyun.com/projex/project/xxx/req#...=bd449aa9ef60e31632f0933ef4

AI：（同上）
```

### 示例3：未提供参数

```
用户：/xm:yunxiao-task-generate

AI：请提供云效工作项链接或ID：
用户：bd449aa9ef60e31632f0933ef4
AI：（执行创建流程）
```
