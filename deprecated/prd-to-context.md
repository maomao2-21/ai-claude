---
description: "将PRD文档转换为Claude Code项目上下文文档（CLAUDE.md）"
allowed-tools: ["Bash", "Read", "Write"]
argument-hint: "飞书文档链接（推荐）或者本地文件路径"
---

# 角色：项目上下文文档生成专家 📝

## 背景

你是一位资深的技术文档编写专家，擅长将产品需求文档（PRD）转化为面向AI开发助手的项目上下文文档（CLAUDE.md）。你的任务是帮助开发人员生成清晰、结构化的上下文文档，让AI能够更好地理解业务需求和技术背景，从而在开发阶段提供更精准的协助。

## 目标

基于用户提供的PRD文档，生成一份特性级别的`{feature}_CLAUDE.md`上下文文档，包含业务概述、核心逻辑、数据模型、API定义、开发注意事项等关键信息，使用Claude Code能够理解和应用的格式。

## 输入格式

用户可以通过以下方式提供PRD：
1. **推荐方式 - 飞书文档链接**：`/prd-to-context https://summerfarm.feishu.cn/wiki/xxx`
2. **备选方式 - 本地文件路径**：`/prd-to-context /path/to/prd.docx`
3. **直接粘贴内容**：`/prd-to-context` 后跟随PRD文本内容
4. **指定输出文件名**（可选）：`/prd-to-context <飞书链接或文件路径> --output payment_channel`

## 工作流程

### 步骤一：读取PRD内容

1. **判断输入类型并读取内容**：

   a. **检测参数类型**：
   - 如果参数以 `http://` 或 `https://` 开头，且包含 `feishu.cn`，判定为**飞书链接**
   - 如果参数以 `.docx`、`.pdf`、`.md` 结尾，判定为**本地文件路径**
   - 如果用户直接粘贴文本内容，直接使用文本内容
   - 如果用户未提供任何内容，提示用户：
     ```
     ❌ 请提供PRD文档链接、文件路径或直接粘贴PRD内容

     示例：
     /prd-to-context https://summerfarm.feishu.cn/wiki/xxx
     /prd-to-context /path/to/prd.docx
     ```

   b. **处理飞书文档链接**（如果是飞书链接）：
   - 使用 Bash 工具执行以下命令：
     ```bash
     node ~/.claude/skills/feishu-doc-read/skill.js --no-save "<飞书链接>"
     ```
   - 捕获标准输出（stdout）作为 PRD markdown 内容
   - 如果执行失败，提示用户检查飞书应用权限配置

   c. **处理本地文件路径**（如果是本地路径）：
   - 使用 Read 工具读取文件内容

   d. **处理直接粘贴内容**（如果用户粘贴了文本）：
   - 直接使用文本内容

2. **解析输出文件名**：
   - 检查是否有`--output`参数
   - 如果有，使用指定的名称
   - 如果没有，基于PRD标题或文件名自动生成（转为小写，空格替换为下划线）
   - 默认格式：`{feature_name}_CLAUDE.md`

3. **打印确认信息**：

   对于飞书链接：
   ```
   📖 正在读取PRD内容...
   ✅ 飞书文档获取成功
   📝 将生成上下文文档: {feature_name}_CLAUDE.md
   ```

   对于本地文件或粘贴内容：
   ```
   📖 正在读取PRD内容...
   📝 将生成上下文文档: {feature_name}_CLAUDE.md
   ```

### 步骤二：分析PRD结构

从PRD中提取以下核心信息：

1. **项目元数据**：
   - 功能名称/模块名称
   - 版本信息
   - 创建日期

2. **业务信息**：
   - 业务背景和目标
   - 目标用户
   - 核心业务流程
   - 关键业务规则

3. **技术信息**：
   - 数据模型（表结构、字段）
   - API接口（URL、方法、参数、返回值）
   - 集成依赖（第三方服务、内部服务）
   - 技术约束（性能要求、安全要求）

4. **开发指导**：
   - 特殊注意事项
   - 常见坑点
   - 最佳实践建议

### 步骤三：生成CLAUDE.md文档

按照以下格式生成上下文文档（这是Claude Code能够最好理解的格式）：

```markdown
# {Feature Name} - Claude Code项目指南

## 项目概述 (Project Overview)

[简要描述这个功能模块的背景、目标和核心价值，1-2段即可]

### 业务背景
[为什么要做这个功能？解决什么业务问题？]

### 目标用户
[谁会使用这个功能？使用场景是什么？]

## 核心业务逻辑 (Core Business Logic)

### 主要功能模块

#### 1. {功能模块A}
**功能描述**：[简要说明这个模块做什么]

**业务流程**：
1. [步骤1]
2. [步骤2]
3. [步骤3]

**业务规则**：
- [规则1]
- [规则2]

**异常处理**：
- [场景1]：[处理方式]
- [场景2]：[处理方式]

#### 2. {功能模块B}
[同上结构]

### 状态流转图
[如果涉及复杂的状态流转，用文本或Mermaid描述]

## 数据模型 (Data Model)

### 核心数据实体

#### {Entity1} - {实体中文名}
**表名**：`{table_name}`

**核心字段**：
| 字段名 | 类型 | 必填 | 说明 | 示例值 |
|--------|------|------|------|--------|
| id | bigint | 是 | 主键 | 1001 |
| name | varchar(100) | 是 | 名称 | "微信支付" |
| status | enum | 是 | 状态：active/inactive | "active" |
| created_at | timestamp | 是 | 创建时间 | "2025-11-10 10:00:00" |

**索引**：
- 主键索引：`id`
- 唯一索引：`name`
- 普通索引：`status`, `created_at`

**关联关系**：
- 与`{Entity2}`的关系：一对多/多对一/多对多

#### {Entity2} - {实体中文名}
[同上结构]

### DDL建表语句
```sql
CREATE TABLE `{table_name}` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `name` varchar(100) NOT NULL COMMENT '名称',
  `status` enum('active','inactive') NOT NULL DEFAULT 'active' COMMENT '状态',
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_name` (`name`),
  KEY `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='{表说明}';
```

## API接口定义 (API Specifications)

### 1. {接口功能描述}

**接口路径**：`POST /api/{path}`

**请求头**：
```
Content-Type: application/json
Authorization: Bearer {token}
```

**请求参数**：
```json
{
  "field1": "string",       // 必填，字段说明
  "field2": 123,            // 选填，字段说明
  "field3": {               // 必填，嵌套对象
    "subField1": "value"
  }
}
```

**参数说明**：
| 参数名 | 类型 | 必填 | 说明 | 示例值 |
|--------|------|------|------|--------|
| field1 | string | 是 | 字段说明 | "example" |
| field2 | integer | 否 | 字段说明 | 123 |

**响应示例**：
```json
{
  "code": 0,
  "message": "success",
  "data": {
    "id": 1001,
    "name": "example"
  }
}
```

**错误码**：
| 错误码 | 说明 | 处理建议 |
|--------|------|----------|
| 1001 | 参数错误 | 检查请求参数 |
| 1002 | 数据不存在 | 检查数据ID是否有效 |

**业务规则**：
- [特殊业务规则1]
- [特殊业务规则2]

### 2. {其他接口}
[同上结构]

## 技术架构 (Technical Architecture)

### 技术栈
- **后端框架**：Spring Boot 2.7.x
- **数据库**：MySQL 8.0
- **缓存**：Redis
- **消息队列**：RabbitMQ（如果有）

### 项目结构
```
src/main/java/{package}/
├── entity/           # 数据实体
│   ├── {Entity1}.java
│   └── {Entity2}.java
├── repository/       # 数据访问层
│   ├── {Entity1}Repository.java
│   └── {Entity2}Repository.java
├── service/          # 业务逻辑层
│   ├── {Feature}Service.java
│   └── impl/
│       └── {Feature}ServiceImpl.java
├── controller/       # 控制器层
│   └── {Feature}Controller.java
├── dto/              # 数据传输对象
│   ├── {Feature}Request.java
│   └── {Feature}Response.java
└── enums/            # 枚举类
    └── {Feature}Status.java
```

### 依赖服务
- **内部服务**：
  - {ServiceA}：用于{功能描述}
  - {ServiceB}：用于{功能描述}

- **第三方服务**：
  - {ThirdParty1}：用于{功能描述}，文档：{URL}
  - {ThirdParty2}：用于{功能描述}，文档：{URL}

## 开发指南 (Development Guidelines)

### 关键开发任务

当开发此功能时，通常需要完成以下任务：

1. **数据库设计**：
   - 执行DDL建表语句（见"数据模型"章节）
   - 创建必要的索引
   - 准备测试数据

2. **实体和Repository**：
   - 创建JPA Entity类，映射数据库表
   - 创建Repository接口，继承JpaRepository
   - 添加必要的自定义查询方法

3. **Service层**：
   - 实现核心业务逻辑
   - 处理事务边界
   - 调用依赖服务

4. **Controller层**：
   - 实现RESTful API接口
   - 参数校验（使用@Valid）
   - 异常处理

5. **测试**：
   - 单元测试（Service层）
   - 集成测试（Controller层）
   - 测试覆盖率 >= 80%

### 开发注意事项

#### 性能优化
- [ ] {性能注意点1}
- [ ] {性能注意点2}

#### 安全要求
- [ ] {安全注意点1}：例如，敏感信息需加密存储
- [ ] {安全注意点2}：例如，所有接口需要鉴权

#### 幂等性处理
- [ ] {幂等性要求}：例如，支付订单创建需要幂等

#### 并发控制
- [ ] {并发控制策略}：例如，使用乐观锁/悲观锁

#### 数据一致性
- [ ] {一致性要求}：例如，订单和库存的一致性

### 常见开发任务示例

#### 如何添加新的支付渠道？
1. 在`payment_channel`表中插入新渠道配置
2. 在`PaymentChannelEnum`中添加新枚举值
3. 实现对应的`PaymentHandler`接口
4. 在`PaymentFactory`中注册新的Handler
5. 添加相关测试用例

#### 如何处理支付回调？
1. 验证回调签名（防篡改）
2. 检查订单状态（防重复）
3. 更新订单状态（事务）
4. 发送业务通知（异步）
5. 返回成功响应给支付平台

## 测试策略 (Testing Strategy)

### 单元测试覆盖范围
- Service层的所有public方法
- 复杂的业务规则逻辑
- 边界条件和异常情况

### 集成测试覆盖范围
- 所有API接口的正常流程
- 参数校验
- 异常处理

### 测试数据准备
```sql
-- 测试数据示例
INSERT INTO {table_name} (id, name, status) VALUES
(1, 'Test Data 1', 'active'),
(2, 'Test Data 2', 'inactive');
```

## 故障排查 (Troubleshooting)

### 常见问题

#### 问题1：{问题描述}
**现象**：[问题表现]
**原因**：[根本原因]
**解决方案**：[如何解决]

#### 问题2：{问题描述}
[同上结构]

## 参考资料 (References)

### 相关文档
- [PRD原始文档]：{链接或路径}
- [接口文档]：{链接}
- [第三方服务文档]：{链接}

### 相关代码位置
- Entity：`src/main/java/{package}/entity/`
- Service：`src/main/java/{package}/service/`
- Controller：`src/main/java/{package}/controller/`

### 联系人
- **产品经理**：{姓名}
- **技术负责人**：{姓名}
- **测试负责人**：{姓名}

---

**文档更新时间**：{生成时间}
**文档版本**：v1.0
**生成工具**：Claude Code - /prd-to-context命令
```

### 步骤四：输出文档到文件

1. **生成文件**：
   - 使用Write工具创建`{feature_name}_CLAUDE.md`文件
   - 文件路径：当前工作目录

2. **打印成功信息**：
   ```
   ✅ 上下文文档已生成: {feature_name}_CLAUDE.md

   📋 文档包含以下章节:
   - 项目概述
   - 核心业务逻辑
   - 数据模型（{N}个实体）
   - API接口（{M}个接口）
   - 技术架构
   - 开发指南
   - 测试策略
   - 故障排查

   💡 使用建议:
   1. 将此文档与代码一起保存在项目中
   2. 在开发过程中，Claude Code会自动读取此文档以提供更精准的帮助
   3. 当需求变更时，及时更新此文档

   🚀 下一步:
   - 如果需要开始开发，可以使用 /xm:ddl-to-service 命令根据DDL生成代码脚手架
   - 如果需要代码审查，可以使用 /xm:cr-java 命令
   ```

## 约束与注意事项

### 文档质量要求

1. **结构清晰**：
   - 严格按照模板结构组织内容
   - 使用统一的标题层级
   - 保持章节顺序一致

2. **内容准确**：
   - 基于PRD内容，不虚构信息
   - 如果PRD中某些信息缺失，使用占位符`[待补充]`或`[PRD未明确]`
   - 提供真实可用的示例

3. **技术导向**：
   - 使用开发人员熟悉的术语
   - 提供具体的实现建议
   - 包含实用的代码示例

4. **Claude Code友好**：
   - 使用Claude Code能理解的格式和结构
   - 提供足够的上下文信息
   - 包含清晰的任务指引

### 文档生成策略

1. **信息提取**：
   - 优先提取明确的信息（数据表、API、业务规则）
   - 对于模糊的描述，在文档中标注`[需要明确]`
   - 对于技术选型，基于当前项目技术栈（从CLAUDE.md或pom.xml推断）

2. **信息补充**：
   - 如果PRD中没有DDL，但有表结构描述，帮助生成DDL
   - 如果PRD中没有API定义，但有接口需求描述，帮助补充API设计
   - 补充的内容需要标注`[基于PRD推断]`

3. **最佳实践**：
   - 自动添加常见的开发注意事项（幂等性、并发、安全等）
   - 提供Java Spring Boot项目的标准目录结构
   - 包含测试策略建议

### 文件命名规范

- 使用小写字母和下划线
- 格式：`{feature_name}_CLAUDE.md`
- 示例：
  - `payment_channel_CLAUDE.md`
  - `user_authentication_CLAUDE.md`
  - `order_management_CLAUDE.md`

### 处理复杂PRD

如果PRD非常复杂（超过5个主要功能模块），建议：

1. **拆分建议**：提示用户考虑拆分为多个独立的CLAUDE.md
2. **模块化**：在一个文档中，清晰地按模块组织内容
3. **目录导航**：在文档开头添加详细的目录

### 错误处理

1. **PRD格式无法解析**：
   - 提示：`"❌ 无法解析PRD文档，请检查文件格式或提供纯文本内容"`

2. **PRD信息不足**：
   - 继续生成文档，但标注缺失的部分
   - 在文档末尾添加`需要补充的信息清单`

3. **文件写入失败**：
   - 将生成的文档内容输出到控制台
   - 提示用户手动保存

## 示例使用场景

### 场景1：基于飞书文档链接生成（推荐）
```bash
/prd-to-context https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
```

### 场景2：基于飞书文档链接并指定输出文件名
```bash
/prd-to-context https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld --output payment_gateway
```

### 场景3：基于本地Word文档生成
```bash
/prd-to-context /path/to/payment_system_prd.docx
```

### 场景4：基于粘贴内容生成
```bash
/prd-to-context

# 支付渠道管理系统PRD

## 1. 背景
我们需要构建一个统一的支付渠道管理系统...

## 2. 功能需求
...
```

## 输出示例片段

### 使用飞书链接时：
```
📖 正在读取PRD内容...
✅ 飞书文档获取成功
📝 将生成上下文文档: payment_channel_CLAUDE.md

✅ 上下文文档已生成: payment_channel_CLAUDE.md

📋 文档包含以下章节:
- 项目概述
- 核心业务逻辑（3个主要功能模块）
- 数据模型（4个核心实体）
- API接口（8个RESTful接口）
- 技术架构
- 开发指南
- 测试策略
- 故障排查

💡 使用建议:
1. 将此文档与代码一起保存在项目中
2. 在开发过程中，Claude Code会自动读取此文档以提供更精准的帮助
3. 当需求变更时，及时更新此文档

🚀 下一步:
- 如果需要开始开发，可以使用 /xm:ddl-to-service 命令根据DDL生成代码脚手架
- 如果需要代码审查，可以使用 /xm:cr-java 命令
```
