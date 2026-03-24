# Claude Code 开发辅助命令使用指南

本文档介绍四个核心开发辅助命令的使用场景和方法。

## 命令概览

| 命令 | 用途 | 核心能力 |
|------|------|----------|
| `/xm:bugfix` | 快速修复本地 bug | 日志分析 + 代码定位 + 测试验证 |
| `/xm:bugfix-yunxiao` | 修复云效平台 bug | 工作项集成 + 自动回写报告 |
| `/xm:trace-frontend-logic` | 追踪前端业务逻辑 | 接口映射 + 字段溯源 |
| `/xm:junit-clover` | 生成单元测试 | 智能测试生成 + 覆盖率报告 |

---

## 一、/xm:bugfix - 快速修复 Bug

### 使用场景

- 本地开发环境发现的 bug
- 有明确错误日志或 TraceID 的问题
- 需要快速定位、修复并验证的场景

### 使用方式

```bash
# 方式1：提供错误描述
/xm:bugfix "用户下单时报空指针异常"

# 方式2：提供 TraceID（推荐）
/xm:bugfix "TraceID: a74e64a6b9024bf6ba2517e72b744c0f 下单失败"

# 方式3：提供错误日志
/xm:bugfix "NullPointerException at OrderService.java:156"
```

### 工作流程

1. **分析定位** → 理解 bug 描述，使用 `sls-log` 查询日志
2. **修复方案** → 提供兼顾性能和可维护性的方案
3. **验证测试** → 编写异常场景 + 正常场景测试用例
4. **运行测试** → 使用 `mvn-tester` 验证，`openclover` 检查覆盖率

### 示例

```bash
/xm:bugfix "订单金额计算错误，TraceID: ea1a40001d1768723562105698"
```

执行后会：
- 查询 SLS 日志定位错误堆栈
- 分析 `OrderService` 中的金额计算逻辑
- 生成修复代码并编写测试用例
- 运行测试确保修复有效

---

## 二、/xm:bugfix-yunxiao - 云效 Bug 自动修复

### 使用场景

- 测试同学在云效提交的 bug
- 需要自动获取 bug 详情并回写修复报告
- 测试环境问题的系统化处理

### 使用方式

```bash
/xm:bugfix-yunxiao "https://devops.aliyun.com/projex/.../bug#...&openWorkitemIdentifier=xxx"
```

### 核心特性

**智能提取调试信息**：
- 从工作项描述中自动提取 TraceID
- 解析 cURL 命令获取 API 路径和请求参数
- 识别订单号、业务单号等关键信息

**三种定位策略**：

| 策略 | 条件 | 方法 |
|------|------|------|
| 策略1 | 有 TraceID | 直接查询 SLS 日志 |
| 策略2 | 有 cURL | 提取参数构建自定义 SLS 查询 |
| 策略3 | 都没有 | 代码搜索 + git 历史分析 |

### 完整工作流

```
获取Bug → 提取调试信息 → 日志分析 → 代码定位 →
生成方案 → 用户确认 → 实施修复 → 运行测试 → 回写云效
```

### 示例

测试同学提交的 bug 描述：
```
标题：下单接口返回500错误
描述：
Eagleeye-Traceid: ea1a40001d1768723562105698
curl -X POST 'https://devadmin.summerfarm.net/order/place' \
  -H 'Content-Type: application/json' \
  -d '{"skuId": 123, "quantity": 2}'
```

执行命令后会：
1. 自动提取 TraceID 和 cURL 信息
2. 查询 SLS 日志定位异常
3. 生成修复方案并征求确认
4. 实施修复并运行测试
5. 将修复报告自动回写到云效工作项

---

## 三、/xm:trace-frontend-logic - 前端逻辑追踪

### 使用场景

- 后端开发需要理解前端业务判断逻辑
- 接口变更前评估影响范围
- 前后端对齐业务逻辑
- Bug 排查，定位数据来源问题

### 使用方式

```bash
/xm:trace-frontend-logic

# 然后描述要分析的业务逻辑：
# - 什么样的订单可以发起极速售后？
# - 什么情况下会显示"立即支付"按钮？
# - 用户在什么条件下可以使用优惠券？
```

### 核心输出

**接口与字段映射表**（最重要的输出）：

| 条件 | 后端接口 | 字段路径 | 值说明 |
|------|----------|----------|--------|
| 是否会员 | `GET /merchant/member-select` | `data.remainAmount` | >0表示有余额 |
| 订单已到货 | `GET /after-sale/deliveryStatus` | `data.delivery` | 1=已到货 |
| 配送状态 | `POST /order/query/detail/orderNo` | `data.orderVO.deliveryStatus` | 2=已完成 |

### 示例

```bash
/xm:trace-frontend-logic
> 什么情况下用户可以申请退款？
```

输出将包含：
- 业务规则（条件之间的 AND/OR 关系）
- 接口与字段映射表
- 数据流向图
- 接口依赖汇总

完成后会询问是否上传到飞书云文档。

---

## 四、/xm:junit-clover - 智能单元测试生成

### 使用场景

- 为现有代码生成高质量单元测试
- 需要覆盖率报告的测试任务
- 根据飞书文档批量生成测试

### 使用方式

```bash
# 方式1：指定类名
/xm:junit-clover OrderService

# 方式2：提供飞书文档URL
/xm:junit-clover "https://xxx.feishu.cn/docx/xxx"
```

### 生成的测试类型

| 类型 | 命名 | 用途 | 依赖处理 |
|------|------|------|----------|
| MockTest | `XXXMockTest` | 覆盖率测试 | `@MockBean` 模拟 |
| Test | `XXXTest` | 开发调试 | `@Autowired` 真实 |

### 关键约束

**测试类位置规范**：
- 必须与 `Application.java` 在**相同包路径**下
- 这是 Spring Boot 集成测试正确运行的前提

**覆盖率目标**：

| 指标 | 目标 |
|------|------|
| 行覆盖率 | >= 80% |
| 分支覆盖率 | >= 70% |
| 方法覆盖率 | >= 90% |

### 示例

```bash
/xm:junit-clover OrderService
```

执行后会：
1. 定位 `OrderService.java` 和 `Application.java`
2. 分析类的依赖关系
3. 使用 `mysql-executor` 查询真实数据结构
4. 生成 `OrderServiceMockTest` 和 `OrderServiceTest`
5. 运行 OpenClover 覆盖率测试
6. 分析并优化直到达标

---

## 核心 Skills 说明

这四个命令都依赖以下核心 Skills，它们是实现自动化的关键：

### 1. sls-log - 日志查询（最重要）

**作用**：查询阿里云 SLS 日志服务，是问题定位的核心能力。

**使用场景**：
- 通过 TraceID 追踪完整请求链路
- 查询特定时间段的错误日志
- 分析异常堆栈和错误上下文

**命令示例**：
```bash
# 使用 TraceID 查询测试环境日志
bash ~/.claude/skills/sls-log/run.sh <trace_id> --dev --hours 24

# 自定义查询（无 TraceID 时）
bash ~/.claude/skills/sls-log/run.sh \
  --query "18770031494 AND \"POST:/order/place\" | select msg,time,traceId from log order by time desc limit 500" \
  --log-store prod-mall-stdout-log \
  --hours 24
```

**为什么重要**：
- 生产/测试环境问题无法本地调试，日志是唯一线索
- TraceID 可以串联整个请求链路，快速定位问题点
- 支持自定义查询，即使没有 TraceID 也能通过业务参数定位

### 2. mysql-executor - 数据库查询

**作用**：直接查询数据库，获取真实数据样本。

**使用场景**：
- Bug 修复时验证数据状态
- 生成测试用例时获取真实数据结构
- 分析数据相关异常

**命令示例**：
```bash
# 查询表结构
bash ~/.claude/skills/mysql-executor/run.sh "DESCRIBE orders"

# 查询示例数据
bash ~/.claude/skills/mysql-executor/run.sh "SELECT * FROM orders WHERE id='xxx'"
```

**为什么重要**：
- 构造测试数据需要了解真实数据结构
- 数据问题导致的 bug 需要查看实际数据状态
- 避免凭空猜测数据格式导致测试不准确

### 3. mvn-tester - 单元测试运行

**作用**：运行 Maven 单元测试，验证修复效果。

**使用场景**：
- Bug 修复后验证
- 新增测试用例后执行
- 回归测试

**命令示例**：
```bash
bash ~/.claude/skills/mvn-tester/mvn-tester.sh OrderServiceTest
```

### 4. openclover - 覆盖率测试

**作用**：生成代码覆盖率报告。

**使用场景**：
- 验证测试用例质量
- 确保关键逻辑被覆盖
- 生成覆盖率指标

**命令示例**：
```bash
# 运行覆盖率测试
bash ~/.claude/skills/openclover/run.sh run OrderServiceMockTest

# 查看覆盖率摘要
bash ~/.claude/skills/openclover/run.sh summary -t OrderService
```

### 5. 云效相关 Skills

| Skill | 作用 |
|-------|------|
| `get-workitem-detail` | 获取云效工作项详情 |
| `post-workitem-comment` | 向工作项发表评论 |

这两个 Skill 使得 `/xm:bugfix-yunxiao` 能够与云效平台深度集成，实现 bug 信息获取和修复报告回写的自动化。

### 6. feishu-doc-read - 飞书文档读取

**作用**：从飞书文档链接提取内容并转换为 Markdown 格式。

**使用场景**：
- 读取飞书上的技术文档、PRD、设计文档
- 将飞书文档内容导入本地进行处理
- 配合 `/xm:junit-clover` 从飞书文档批量生成测试

**命令示例**：
```bash
# 只查看内容（推荐）
bash ~/.claude/skills/feishu-doc-read/run.sh --no-save "https://xxx.feishu.cn/wiki/xxx"

# 导出并保存为本地文件
bash ~/.claude/skills/feishu-doc-read/run.sh "https://xxx.feishu.cn/wiki/xxx"

# 包含图片（需要多模态模型）
bash ~/.claude/skills/feishu-doc-read/run.sh --with-images --no-save "https://xxx.feishu.cn/wiki/xxx"
```

**支持的文档格式**：
- `wiki` - 知识库文档
- `docs` - 旧版文档
- `docx` - 新版文档

**为什么重要**：
- 打通飞书与本地开发环境，无需手动复制粘贴
- 支持从飞书文档自动提取需要测试的类列表
- 技术方案、PRD 等文档可直接读取并分析

### 7. feishu-doc-write - 飞书文档写入

**作用**：将本地 Markdown 文件导入为飞书在线文档。

**使用场景**：
- 将分析报告、技术方案上传到飞书分享
- `/xm:trace-frontend-logic` 完成后上传结果
- 代码审查报告、Bug 修复报告归档

**命令示例**：
```bash
# 推荐方式：使用文件路径
bash ~/.claude/skills/feishu-doc-write/run.sh --title "文档标题" --file "/tmp/your_document.md"

# 备选方式：直接传入内容（适合短内容）
bash ~/.claude/skills/feishu-doc-write/run.sh --title "文档标题" --markdown "Markdown内容"
```

**推荐工作流程**：
1. 将 Markdown 内容写入本地临时文件（如 `/tmp/xxx.md`）
2. 使用 `--file` 参数调用此 Skill 导入到飞书

**为什么重要**：
- 分析结果一键上传飞书，方便团队协作
- 本地文件作为备份，导入失败可重试
- 避免命令行参数过长的问题

### 8. draw-mermaid-diagram - Mermaid 图表生成

**作用**：生成精确的 Mermaid 图表代码，支持 21 种图表类型。

**使用场景**：
- 绘制流程图、时序图、类图等
- 可视化系统架构、业务流程
- 生成项目甘特图、ER 图
- 将文字描述转换为可视化图表

**支持的图表类型**：

| 优先级 | 图表类型 | 适用场景 |
|--------|----------|----------|
| P0 | 流程图 `flowchart` | 流程、决策、工作流 |
| P0 | 时序图 `sequenceDiagram` | API调用、消息传递 |
| P0 | 类图 `classDiagram` | OOP设计、类关系 |
| P0 | 状态图 `stateDiagram-v2` | 状态机、生命周期 |
| P0 | 甘特图 `gantt` | 项目计划、时间线 |
| P1 | ER图 `erDiagram` | 数据库设计 |
| P1 | 饼图 `pie` | 数据占比 |
| P1 | 思维导图 `mindmap` | 知识结构、头脑风暴 |
| P1 | 时间轴 `timeline` | 历史事件、里程碑 |
| P1 | Git图 `gitGraph` | 分支策略 |

**使用示例**：
```
用户：帮我画一个用户登录的时序图

Claude 会：
1. 分析需求，选择 sequenceDiagram
2. 读取语法文档确保正确性
3. 生成 Mermaid 代码
4. 自动校验语法（最多重试3次）
5. 返回可直接使用的代码
```

**输出示例**：
```mermaid
sequenceDiagram
    autonumber
    participant U as 用户
    participant F as 前端
    participant A as 认证服务

    rect rgb(230, 240, 255)
        Note over U,F: 输入阶段
        U->>F: 输入凭证
        F->>F: 验证表单
    end

    rect rgb(255, 245, 230)
        Note over F,A: 认证阶段
        F->>+A: 登录请求
        alt 密码正确
            A-->>-F: 返回 token
        else 密码错误
            A-->>F: 401 未授权
        end
    end
```

**为什么重要**：
- 技术方案、设计文档离不开图表
- 自动校验确保语法正确，可直接渲染
- 支持颜色、注释等高级特性，提升可读性
- 21 种图表类型覆盖几乎所有可视化需求

---

## 使用建议

1. **有 TraceID 优先使用**：TraceID 是定位问题最高效的方式
2. **善用 mysql-executor**：真实数据比猜测更可靠
3. **测试验证不可省略**：修复后必须运行测试确认
4. **云效 bug 用 bugfix-yunxiao**：自动化程度更高，支持报告回写
5. **前后端协作用 trace-frontend-logic**：快速对齐接口字段
6. **善用飞书文档 Skills**：读取 PRD/技术方案，上传分析报告，打通文档协作
7. **图表可视化用 draw-mermaid-diagram**：技术方案、架构设计离不开图表

---

## Skills 快速参考表

| Skill | 用途 | 典型命令 |
|-------|------|----------|
| `sls-log` | 日志查询 | `bash ~/.claude/skills/sls-log/run.sh <traceId> --dev` |
| `mysql-executor` | 数据库查询 | `bash ~/.claude/skills/mysql-executor/run.sh "SELECT ..."` |
| `mvn-tester` | 运行测试 | `bash ~/.claude/skills/mvn-tester/mvn-tester.sh TestClass` |
| `openclover` | 覆盖率报告 | `bash ~/.claude/skills/openclover/run.sh run TestClass` |
| `feishu-doc-read` | 读取飞书文档 | `bash ~/.claude/skills/feishu-doc-read/run.sh --no-save "URL"` |
| `feishu-doc-write` | 写入飞书文档 | `bash ~/.claude/skills/feishu-doc-write/run.sh --title "标题" --file "file.md"` |
| `draw-mermaid-diagram` | 生成图表 | 直接描述需求，自动生成 Mermaid 代码 |
| `get-workitem-detail` | 获取云效工作项 | 由 `/xm:bugfix-yunxiao` 自动调用 |
| `post-workitem-comment` | 发表云效评论 | 由 `/xm:bugfix-yunxiao` 自动调用 |
