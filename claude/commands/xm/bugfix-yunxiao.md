---
allowed-tools: Bash(java:*), Bash(mvn:*), Bash(find:*), Bash(grep:*), Read(*), Write(*), Edit(*), Glob(*), Grep(*), Skill(get-workitem-detail), Skill(post-workitem-comment), Skill(sls-log), Skill(mysql-executor), Skill(mvn-tester), Skill(memory:memory-search), AskUserQuestion
description: 自动修复云效测试环境bug，支持日志分析、代码定位、修复验证和结果回写
argument-hint: "云效bug链接"
---

## Context

- 应用路径: !`pwd`
- 云效Bug链接: $ARGUMENTS

## 重要：从工作项中提取调试信息

从工作项描述中自动提取以下调试信息（如果测试同学提供）：

- **TraceID**：
  - 从描述/标题中提取 `Eagleeye-Traceid`、`TraceID`、`traceId` 等关键词后的值
  - 常见格式：`TraceID: xxx` 或 `Eagleeye-Traceid: xxx`
  
- **cURL命令**：
  - 从描述中查找 `curl` 命令（通常是多行文本）
  - 如果找到cURL，提取以下信息：
    - URL和API路径
    - 请求方法（GET/POST/PUT/DELETE等）
    - 关键请求参数（可能包含业务单号、订单ID等）
    - 请求头中的TraceID（如果有）
  
- **其他辅助信息**：
  - 订单号、业务单号等
  - 复现时间
  - 环境信息（测试环境/预发布等）

提取后记录这些信息用于后续分析。

## 核心指令

### 0. 回顾项目 Memory（推荐）

使用 `/memory:memory-search` 搜索相关历史决策，了解类似问题的修复方案和技术约定。

> 如果提示 skill 不存在，请运行 `setup_claude_code.sh` 安装 Memory Plugin。

### 1. 获取Bug信息并提取调试信息

- 调用 `get-workitem-detail` Skill获取工作项详情：
  ```bash
  bash ~/.claude/skills/get-workitem-detail/scripts/get_workitem_detail.sh "$ARGUMENTS"
  ```
- 提取关键信息：标题、描述、负责人、优先级等

#### 自动提取调试信息

从工作项描述和标题中智能提取以下信息：

**1. TraceID提取**
- 搜索关键词：`Eagleeye-Traceid`、`TraceID`、`traceId`、`trace_id` 等
- 常见格式识别：
  - `TraceID: ea1a40001d1768723562105698 9d0008`
  - `Eagleeye-Traceid: ea1a40001d1768723562105698 9d0008`
  - 代码块中的traceId字段
- 提取后的TraceID来源标记为"工作项描述"

**2. cURL命令提取**
- 在描述中查找以 `curl` 开头的命令（可能跨多行）
- 如果找到，解析提取：
  - **URL**: 完整URL和API路径（如 `https://devadmin.summerfarm.net/order/1/20`）
  - **请求方法**: 从 `-X` 参数提取，或从URL判断（默认GET）
  - **关键参数**: 
    - URL参数（如 `?status=3&recycle=0`）
    - POST Body（如果是POST请求）
  - **请求头中的TraceID**: 检查 `-H` 参数中是否包含traceId相关头部
  - **API路径**: 提取路径部分用于定位Controller（如 `/order/1/20`）

**3. 其他业务信息**
- 订单号、工单号等业务标识
- 复现时间（用于日志查询时间范围）
- 环境标识（dev/test/qa等）

#### TraceID优先级策略

按以下优先级获取TraceID：
1. 从工作项描述/标题文本中提取的TraceID
2. 从cURL命令的请求头中提取的TraceID
3. 从cURL命令的响应头说明中提取的TraceID

最终使用优先级最高的有效TraceID。

- 向用户展示bug基本信息及提取的调试信息：
  ```
  Bug #{serialNumber}: {subject}
  状态：{status}
  负责人：{assignedTo}
  优先级：{priority}
  
  调试信息：
  - TraceID：{traceId}（来源：{source}）
  - API路径：{api_path}（如果从cURL提取）
  - 请求方法：{http_method}
  - 关键参数：{key_params}
  - 订单号/业务单号：{business_id}（如果有）
  ```

### 2. 问题定位与分析

#### 2.1 日志分析策略

**策略1：有TraceID（最优）**

- 如果提取到TraceID，优先使用TraceID查询
- 调用 `sls-log` skill查询**测试环境**日志：
  ```bash
  bash ~/.claude/skills/sls-log/run.sh <trace_id> --dev --hours 24
  ```
  - `--dev`: 使用测试环境（会自动遍历 dev-backend-log, dev2-backend-log, qa-backend-log）
  - 不需要指定 app_name，避免应用名推断错误

**策略2：无TraceID但有cURL（次优）**

如果没有TraceID但从工作项中提取到了cURL信息，使用**自定义查询语句**：

1. **从cURL提取查询关键词**：
   - API路径（如 `POST:/order/upsert/place-order/v3`）
   - 业务参数：
     - 订单号（如 URL中的orderNo参数）
     - 手机号（如果在请求体中）
     - 业务单号、SKU等其他标识
   - 请求时间（如果bug描述中有复现时间）

2. **构建自定义SLS查询**：
   ```bash
   # 示例1：使用API路径 + 业务参数
   bash ~/.claude/skills/sls-log/run.sh \
     --query "<业务参数> AND \"<API路径>\" | select msg,time,traceId from log order by time desc limit 500" \
     --log-store <logstore> \
     --hours 24
   
   # 示例2：使用手机号 + 接口
   bash ~/.claude/skills/sls-log/run.sh \
     --query "18770031494 AND \"POST:/order/upsert/place-order/v3\" | select msg,time,traceId from log order by time desc limit 500" \
     --log-store prod-mall-stdout-log \
     --hours 24
   
   # 示例3：使用订单号
   bash ~/.claude/skills/sls-log/run.sh \
     --query "ORD20260118001 | select msg,time,traceId from log order by time limit 1000" \
     --log-store prod-mall-stdout-log \
     --hours 24
   ```

3. **LogStore选择**：
   - 测试环境：不需要指定，`--dev` 会自动遍历
   - 生产环境：根据应用推断（如 `prod-mall-stdout-log`）
   - 如果不确定：可以先尝试最可能的LogStore

4. **从查询结果中提取TraceID**：
   - 查询结果会包含 `traceId` 字段
   - 选择最相关的日志记录的TraceID
   - 然后使用TraceID进行完整的日志分析

**策略3：既无TraceID也无cURL（兜底）**

- 使用代码搜索和git历史分析（见2.3节）

**日志分析内容**：

无论通过哪种方式获取到日志，都要分析：
- 识别异常堆栈
- 定位错误发生的代码位置（类名、方法名、行号）
- 提取错误消息和上下文
- 理解业务场景和请求参数
- 如果通过cURL找到了TraceID，记录下来用于后续完整分析

#### 2.2 数据库分析（如需要）

- 如果bug描述中提到业务单号、订单号等
- 或者日志显示数据相关异常
- 使用 `mysql-executor` 查询相关数据：
  ```bash
  bash ~/.claude/skills/mysql-executor/run.sh "SELECT * FROM orders WHERE id='xxx'"
  ```
- 分析数据状态是否异常

#### 2.3 代码分析（无TraceID场景或辅助定位）

**优先策略：利用cURL信息快速定位**

- **如果从工作项中提取到了cURL信息**：
  - 从API路径定位Controller（如 `/order/1/20` → `OrderController`）
  - 搜索对应的 `@RequestMapping`、`@GetMapping`、`@PostMapping` 等注解
  - 根据请求参数定位相关的Service层方法
  - 这可以将问题范围缩小到具体的几个方法
  - **这是最高效的定位方式**

**备用策略：关键词搜索**

- 根据bug描述提取关键词
- 使用 Grep 搜索相关代码：
  - 搜索错误消息
  - 搜索相关类名/方法名
  - 搜索业务逻辑关键词
  - 搜索API路径映射
- 分析最近的git提交历史：
  ```bash
  git log --oneline --since="3 days ago" -- <related_files>
  ```
- 找到可能的问题代码

### 3. 生成修复方案

- 分析根本原因：
  - 空指针异常？
  - 并发问题？
  - 业务逻辑错误？
  - 配置问题？
  - 数据问题？
- 设计修复方案：
  - 确保方案合理、安全
  - 考虑性能影响
  - 考虑可维护性
- 准备代码修改：
  - 明确需要修改的文件和行号
  - 编写修复代码
- 设计测试用例：
  - **异常场景**：复现bug的测试用例
  - **正常场景**：验证修复后的正常逻辑

### 4. 用户确认（关键步骤）

- 生成完整的修复方案报告：
  ```markdown
  ## Bug修复方案

  ### Bug信息
  - Bug编号：QTING-xxx
  - 标题：xxx
  - TraceID：xxx（来源：xxx）
  - 请求信息：
    - API路径：xxx（如果提供了cURL）
    - 请求方法：GET/POST
    - 关键参数：xxx

  ### 问题分析
  #### 根本原因
  [详细说明问题根本原因]

  #### 请求上下文（如果有cURL）
  [从cURL中提取的关键信息]

  #### 日志分析
  [关键日志摘录]

  ### 修复方案
  #### 需要修改的文件
  - src/main/java/UserService.java:45

  #### 修改内容
  [展示具体的代码修改]

  ### 测试计划
  - 异常场景测试：xxx
  - 正常场景测试：xxx
  ```

- 使用 `AskUserQuestion` 询问用户是否继续修复
- **如果用户拒绝**：
  - 保存分析报告到本地文件（如 `./bug_analysis_report.md`）
  - 提示用户查看报告
  - 结束流程

### 5. 实施修复

- 修改相关代码文件（使用 Edit 工具）
- 编写或更新单元测试（至少包含异常场景和正常场景）
- 确保代码符合现有规范（缩进、命名等）
- **不要**添加不必要的注释或改动无关代码

### 6. 测试验证

- 使用 `mvn-tester` 运行相关单元测试：
  ```bash
  bash ~/.claude/skills/mvn-tester/mvn-tester.sh <TestClass>
  ```
- 检查测试结果：
  - ✅ 如果测试通过：继续下一步
  - ❌ 如果测试失败：
    - 分析失败原因
    - 询问用户是否调整方案
    - **不回写云效**（避免误导）

### 7. 回写云效评论

- 生成修复报告（Markdown格式）：
  ```markdown
  # Bug #{serialNumber} 修复报告

  ## 一、Bug信息
  - 标题：{subject}
  - TraceID：{traceId}（来源：{traceId_source}）
  - 负责人：{assignedTo}
  - 请求信息（如果有）：
    - API：{api_path}
    - 方法：{http_method}
    - 参数：{key_params}

  ## 二、问题分析
  ### 根本原因
  {root_cause_description}

  ### 日志分析
  ```
  {log_excerpt}
  ```

  ## 三、修复方案
  ### 代码修改
  {list_of_modified_files}

  ### 修改详情
  ```java
  // 修复前
  {before_code}

  // 修复后
  {after_code}
  ```

  ## 四、测试验证
  - ✅ 单元测试通过
  - ✅ 测试用例：{test_cases}

  ## 五、总结
  {summary}

  ---
  修复人：Claude Code AI
  时间：{timestamp}
  ```

- 保存报告到临时文件（如 `/tmp/fix_report_{timestamp}.md`）
- 调用 `post-workitem-comment` 发表评论：
  ```bash
  bash ~/.claude/skills/post-workitem-comment/scripts/post_comment.sh \
    --file /tmp/fix_report_{timestamp}.md \
    --workitem "$ARGUMENTS"
  ```
- **如果API失败**：
  - 保存报告到本地（如 `./bug_fix_report_{serialNumber}.md`）
  - 提示用户手动复制到云效

### 8. 总结与建议

- 输出修复摘要：
  ```
  ✅ Bug修复完成

  修改的文件：
  - src/main/java/UserService.java

  测试结果：
  - 单元测试：通过

  云效评论：
  - 已自动发表修复报告
  - Bug URL: {bug_url}
  ```

- 提供后续建议（如需要）：
  - 是否需要提交代码并推送？
  - 是否需要创建PR？
  - 是否需要通知相关人员？

## 错误处理策略

### 场景1：无TraceID
- **处理方式**：
  1. 检查工作项描述中是否有cURL信息
  2. **如果有cURL，使用双重策略**：
     - **策略A：SLS日志查询（优先）**
       - 从cURL提取API路径、业务参数（订单号、手机号等）
       - 构建自定义SLS查询语句（见2.1节策略2）
       - 从查询结果中可能找到TraceID，转为完整日志分析
       - 即使找不到TraceID，也能从业务日志中分析问题
     - **策略B：代码定位（辅助）**
       - 从cURL提取API路径
       - 定位对应的Controller代码
       - 缩小问题范围到具体的几个方法
  3. **如果也没有cURL**：
     - 使用代码搜索和git历史分析
     - 根据bug描述关键词搜索代码
     - 查看最近的提交记录
     - 分析可能相关的业务模块
  4. 如果仍无法定位，生成分析报告，说明需要更多信息（建议测试同学提供TraceID或cURL）

### 场景2：无法定位问题
- **处理方式**：不强制修复，生成可疑点列表
- 列出可能的问题代码位置
- 建议增加日志或复现测试
- 保存分析报告供用户参考

### 场景3：测试失败
- **处理方式**：询问用户调整方案，不回写云效
- 分析测试失败的原因
- 询问用户：
  - 是否调整修复方案？
  - 是否修改测试用例？
  - 是否需要人工介入？

### 场景4：API调用失败
- **处理方式**：保存到本地，提示手动操作
- 将修复报告保存到本地文件
- 提供完整的bug URL
- 提示用户手动复制评论内容

## 注意事项

1. **务必用户确认**：修复前必须获得用户明确确认
2. **自动提取调试信息**：从工作项描述中智能提取TraceID、cURL、业务单号等信息
3. **TraceID优先级**：工作项描述 > cURL请求头 > cURL响应头说明
4. **充分利用cURL**：
   - **优先**：用于SLS日志查询（提取业务参数构建自定义查询）
   - **辅助**：用于代码定位（提取API路径定位Controller）
   - cURL是最强大的调试信息来源
5. **测试验证**：修复后必须运行测试，测试失败不回写云效
6. **简洁修复**：只修改必要的代码，不做额外优化
7. **保存记录**：所有关键步骤都保存中间结果供后续查看
8. **错误友好**：遇到错误时给出明确的提示和建议

## 使用示例

### 示例1：有TraceID的后端bug

```
用户：/xm:bugfix-yunxiao "https://devops.aliyun.com/projex/.../bug#...&openWorkitemIdentifier=xxx"

流程：
1. 获取bug详情 ✓
2. 提取TraceID ✓
3. 查询SLS日志 ✓
4. 定位代码问题 ✓
5. 生成修复方案 ✓
6. 用户确认 ✓
7. 实施修复 ✓
8. 运行测试 ✓
9. 回写云效 ✓
```

### 示例2：无TraceID的前端bug

```
用户：/xm:bugfix-yunxiao "https://devops.aliyun.com/projex/.../bug#...&openWorkitemIdentifier=yyy"

流程：
1. 获取bug详情 ✓
2. 无TraceID，使用代码搜索 ✓
3. 根据描述关键词搜索代码 ✓
4. 生成修复方案 ✓
5. 用户确认 ✓
6. 实施修复 ✓
7. 回写云效 ✓
```
