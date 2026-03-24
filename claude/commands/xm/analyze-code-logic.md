---
description: "分析Java方法的核心逻辑，关注Dubbo调用和SQL，并生成飞书文档"
allowed-tools: ["Bash", "Bash(node:*)", "Bash(find:*)", "Bash(grep:*)", "Bash(cat:*)", "Bash(rm:*)", "Bash(git:*)", "Bash(date:*)", "Read(*)", "Glob(*)", "Grep(*)", "Write(*)", "Write(/tmp/*)", "Skill", "Skill(feishu-doc-write:*)", "LSP"]
---

# 代码逻辑分析命令 (analyze-code-logic)

## 功能概述

`/xm:analyze-code-logic` 是一个智能代码分析工具，用于深度分析Java方法的核心逻辑，特别关注Dubbo RPC调用和SQL语句，并自动生成飞书文档报告。

### 核心特点
- **零交互设计**：配置完整工具权限，输入方法路径后全程自动化，无需任何确认
- **智能方法定位**：支持简单类名或完整类路径，自动定位目标方法
- **Dubbo调用识别**：准确识别Dubbo RPC调用，列出接口和方法名
- **SQL语句提取**：提取SQL语句，分析核心字段和操作
- **核心逻辑聚焦**：抓住主要逻辑流程，避免细节冗余
- **飞书文档输出**：自动生成文档并上传到飞书，返回链接

## 使用方法

### 基本用法（交互式）

```bash
# 第1步：输入命令（无需参数）
/xm:analyze-code-logic

# 第2步：Claude 会询问方法路径
# 您输入方法路径，例如：
UserService.getUserInfo

# 第3步：自动分析并生成飞书文档
# 无需任何交互，稍等片刻即可获得文档链接
```

### 使用示例

**示例1：分析简单Service方法**
```
User: /xm:analyze-code-logic
Claude: 请提供要分析的方法路径（格式：类名.方法名）
User: UserService.getUserInfo
Claude: 🔍 开始分析... [自动完成所有步骤] ✅ 文档链接：...
```

**示例2：使用完整类路径**
```
User: /xm:analyze-code-logic
Claude: 请提供要分析的方法路径（格式：类名.方法名）
User: com.example.service.OrderService.createOrder
Claude: 🔍 开始分析... [自动完成] ✅ 文档链接：...
```

**重要特性**：
- **无需参数启动**：直接输入命令，Claude 会询问方法路径
- **全自动执行**：输入方法路径后，自动完成分析、生成、上传
- **零交互设计**：已配置完整工具权限（Read(*), Write(*), Glob(*), Grep(*), Bash 等），整个过程无需任何确认或选择
- **真正后台运行**：输入方法路径后可以切换到其他窗口工作，回来直接看结果

**方法路径格式**：
- 支持简单类名（如 `UserService.getUserInfo`）
- 支持完整类路径（如 `com.example.service.UserService.getUserInfo`）
- 方法名不需要包含参数类型
- 如果存在重载方法，将分析所有重载版本

## 工作流程

```
用户输入命令 /xm:analyze-code-logic（无参数）
  ↓
Claude 询问方法路径
  ↓
用户输入方法路径（如：UserService.getUserInfo）
  ↓
【以下步骤全自动执行，无需用户交互】
  ↓
解析类名和方法名
  ↓
定位目标类文件
  ↓
读取并分析方法代码
  ↓
识别核心逻辑
  - Dubbo RPC调用
  - SQL语句
  - 业务流程
  - 异常处理
  ↓
生成Markdown分析报告
  ↓
保存到临时文件
  ↓
自动调用 feishu-doc-write 上传
  ↓
返回飞书文档链接
  ↓
清理临时文件
```

**关键点**：
- 命令已配置完整的工具权限：`Read(*)`, `Write(*)`, `Glob(*)`, `Grep(*)`, `Bash(node/find/grep/cat/rm/git/date:*)`
- 整个分析和上传过程 100% 自动化
- **用户输入方法路径后无需任何操作**，可以切换到其他软件工作
- 不会弹出任何确认框、不会询问任何问题，完全无人值守执行

## 实现指南

**重要说明**：
- 本命令采用交互式设计，用户无需在命令后提供参数
- **仅在开始时询问一次方法路径**，之后全程自动化
- 已配置完整工具权限（Read(*), Write(*) 等），**禁止添加任何确认、选择或询问逻辑**
- 用户输入方法路径后，应能立即切换到其他窗口，回来直接看到结果

### 步骤1：询问用户输入方法路径

1. **主动询问**：
   - 当用户输入 `/xm:analyze-code-logic` 后，立即向用户询问方法路径
   - 提示用户输入格式：`类名.方法名`

   示例提示语：
   ```
   请提供要分析的方法路径（格式：类名.方法名）

   示例：
   - UserService.getUserInfo
   - com.example.service.OrderService.createOrder
   ```

2. **等待用户输入**：
   - 用户会输入方法路径，如：`UserService.getUserInfo`
   - 接收到输入后，立即开始后续分析流程

3. **解析用户输入**：
   - 验证格式是否为 `类名.方法名`
   - 提取类名和方法名

   ```bash
   # 示例：UserService.getUserInfo
   # 类名：UserService
   # 方法名：getUserInfo
   ```

4. **格式错误处理**：
   如果用户输入格式不正确，友好提示：
   ```
   ❌ 格式错误，请使用格式：类名.方法名

   正确示例：
   - UserService.getUserInfo
   - com.example.service.OrderService.createOrder

   请重新输入方法路径：
   ```

### 步骤2：定位目标类文件（自动执行）

1. **查找类文件**：
   ```bash
   # 方法1：使用简单类名查找
   find . -name "${类名}.java" -type f | grep -E "src/main/java"

   # 方法2：使用完整类路径查找
   # 将包名转换为路径：com.example.service -> com/example/service
   ```

2. **验证文件存在**：
   - 如果找到多个匹配文件，自动选择最相关的（优先选择 service/impl 等目录）
   - 如果未找到文件，输出错误信息并终止
   - **不询问用户确认**，自动选择最佳匹配

3. **输出日志**：
   ```
   🔍 正在定位目标类...
   ✅ 找到类文件：src/main/java/com/example/service/UserService.java
   ```

### 步骤3：读取并分析方法代码

1. **读取类文件**：
   ```bash
   # 使用Read工具读取完整的类文件
   ```

2. **定位目标方法**：
   - 搜索方法定义：`public/private/protected.*方法名\s*\(`
   - 提取方法体：从方法开始的 `{` 到匹配的 `}`
   - 如果有重载方法，分析所有重载版本

3. **分析方法依赖**：
   - 识别类的成员变量（可能是注入的依赖）
   - 识别方法中调用的其他方法
   - 识别导入的外部类

4. **输出日志**：
   ```
   📖 正在分析方法逻辑...
   - 方法名：getUserInfo
   - 方法签名：public UserDTO getUserInfo(Long userId)
   - 代码行数：45行
   ```

### 步骤4：核心逻辑分析

**分析重点**（按优先级排序）：

**重要提示**：核心业务流程是分析的重点，需要放在报告的最前面，并包含 mermaid 流程图。

#### 1. 核心业务流程（最重要，放报告第一位）

提取关键步骤：
- 参数校验
- 数据查询
- 业务逻辑处理
- 状态变更
- 返回结果

**必须包含 mermaid 流程图**：
```markdown
### 流程图

\```mermaid
graph TD
    A[开始] --> B[参数校验]
    B --> C{用户是否存在?}
    C -->|否| D[抛出异常]
    C -->|是| E[查询用户基础信息]
    E --> F[查询扩展信息]
    F --> G[数据转换]
    G --> H[返回结果]
\```

### 详细步骤

1. **参数校验**：检查 userId 是否为空，校验用户权限

2. **查询用户基础信息**：
   - 调用 Dubbo 接口 `UserFacade.getUserById()` 获取用户基础信息
   - 如果用户不存在，抛出 `UserNotFoundException`

3. **查询扩展信息**：
   - 通过 `UserMapper.selectUserDetailById()` 查询数据库中的扩展信息
   - 合并基础信息和扩展信息

4. **数据转换与返回**：
   - 将内部模型转换为 DTO 对象
   - 返回 `UserDTO` 给调用方
```

**注意**：
- mermaid 流程图要简洁，突出主要流程
- 不要画得太复杂，5-10个节点即可
- 使用决策节点（菱形）表示关键判断
- 详细步骤按业务逻辑顺序列出，聚焦核心流程

#### 2. Dubbo RPC调用识别

识别模式：
- 成员变量注解：`@Reference`、`@DubboReference`
- 方法调用模式：`xxxService.methodName()`、`xxxFacade.methodName()`

输出格式：
```markdown
### Dubbo RPC 调用

1. **用户信息查询**
   - 接口：`com.example.api.UserFacade`
   - 方法：`getUserById(Long userId)`
   - 用途：获取用户基础信息

2. **订单数据查询**
   - 接口：`com.example.order.api.OrderQueryFacade`
   - 方法：`queryUserOrders(Long userId, Integer pageSize)`
   - 用途：查询用户历史订单列表
```

#### 3. SQL语句提取

识别模式：
- MyBatis Mapper调用：`xxxMapper.select*()`、`xxxMapper.insert*()`、`xxxMapper.update*()`
- 如果可能，尝试定位Mapper XML文件，提取实际SQL

输出格式：
```markdown
### SQL操作

1. **查询用户详情**
   - Mapper方法：`UserMapper.selectUserById(Long userId)`
   - SQL（简化）：
     ```sql
     SELECT user_id, username, email, phone, status, create_time
     FROM user
     WHERE user_id = #{userId} AND is_deleted = 0
     ```
   - 核心字段：user_id（主键）、status（状态）、is_deleted（逻辑删除标记）

2. **更新用户状态**
   - Mapper方法：`UserMapper.updateUserStatus(Long userId, Integer status)`
   - SQL（简化）：
     ```sql
     UPDATE user
     SET status = #{status}, update_time = NOW()
     WHERE user_id = #{userId}
     ```
   - 核心字段：status（状态更新）、update_time（更新时间）
```

#### 4. 优化点识别

**重要**：这部分要简洁，只列出1-2个最核心的待优化点，不要啰嗦。

关注点：
- 性能问题（如 N+1 查询、缓存缺失）
- 并发安全（如缓存一致性、并发控制）
- 代码质量（如重复代码、过深嵌套）
- 数据一致性问题

输出格式：
```markdown
### 优化点

- **缓存缺失**：用户信息查询未使用缓存，建议添加 Redis 缓存减少数据库压力
- **N+1查询风险**：批量查询场景可能存在N+1问题，建议使用批量查询接口
```

**注意**：
- 只列出真正值得优化的点，不要为了凑数而编造
- 每个优化点简洁明了，1行描述即可
- 如果代码质量很好，没有明显优化点，可以写"无明显优化点"或"代码质量较好"

### 步骤5：生成Markdown分析报告

**准备工作**：
1. 获取当前 git 分支名：
   ```bash
   git branch --show-current
   ```
   将分支名填入报告的"当前分支"字段

2. 获取当前日期：
   ```bash
   date +%Y-%m-%d
   ```
   填入"分析时间"字段

**报告模板**：

```markdown
# 方法逻辑分析：{类名}.{方法名}

## 📋 基本信息

- **类名**：`com.example.service.UserService`
- **方法名**：`getUserInfo`
- **方法签名**：`public UserDTO getUserInfo(Long userId)`
- **分析时间**：2025-12-24
- **当前分支**：`feature/user-info-optimization`
- **代码路径**：`src/main/java/com/example/service/UserService.java:{行号}`

## 🎯 方法概述

[简要描述方法的作用，1-2句话]

## 🔄 核心业务流程

### 流程图

```mermaid
graph TD
    A[开始] --> B[参数校验]
    B --> C{用户是否存在?}
    C -->|否| D[抛出异常]
    C -->|是| E[查询用户基础信息]
    E --> F[查询扩展信息]
    F --> G[数据转换]
    G --> H[返回结果]
```

### 详细步骤

1. **参数校验**：检查 userId 是否为空，校验用户权限

2. **查询用户基础信息**：
   - 调用 Dubbo 接口 `UserFacade.getUserById()` 获取用户基础信息
   - 如果用户不存在，抛出 `UserNotFoundException`

3. **查询扩展信息**：
   - 通过 `UserMapper.selectUserDetailById()` 查询数据库中的扩展信息
   - 合并基础信息和扩展信息

4. **数据转换与返回**：
   - 将内部模型转换为 DTO 对象
   - 返回 `UserDTO` 给调用方

## 📞 Dubbo RPC 调用

[如果有 Dubbo 调用，列出详细信息；否则显示"无"]

## 🗄️ SQL 操作

[如果有 SQL 操作，列出详细信息；否则显示"无"]

## 💡 优化点

[简要列出1-2个待优化点，聚焦核心问题，避免啰嗦]

## 📊 方法依赖关系

- **依赖的Service/Facade**：[列出注入的依赖]
- **调用的Mapper**：[列出使用的Mapper]
- **调用的内部方法**：[列出调用的本类或其他类方法]

---

*本文档由 Claude Code 自动生成*
```

### 步骤6：保存临时文件

```bash
# 生成唯一的临时文件名
timestamp=$(date +%s)
temp_file="/tmp/code_analysis_${timestamp}.md"

# 使用Write工具保存Markdown内容
```

### 步骤7：调用Skill上传飞书

```bash
# 生成文档标题
title="方法逻辑分析：${类名}.${方法名}"

# 调用 feishu-doc-write skill
node ~/.claude/skills/feishu-doc-write/skill.js \
  --title "${title}" \
  --markdown "$(cat ${temp_file})"
```

**输出日志**：
```
📤 正在上传到飞书...
```

### 步骤8：显示结果

**成功时**：
```
✅ 分析完成！文档已上传到飞书

📄 标题：方法逻辑分析：UserService.getUserInfo
🔗 链接：https://summerfarm.feishu.cn/docx/xxxxx
📁 位置：个人空间

分析摘要：
- Dubbo调用：2个
- SQL操作：3个
- 核心流程：4步
```

**失败时**：
```
❌ 分析失败：{错误信息}

可能的原因：
1. 方法未找到
2. 文件读取失败
3. 飞书文档上传失败

请检查后重试。
```

### 步骤9：清理临时文件

```bash
rm -f ${temp_file}
```

## 分析技巧

### Dubbo调用识别技巧

1. **查找注解**：
   ```java
   @Reference
   @DubboReference
   @Autowired // 如果是本地服务降级
   ```

2. **识别命名模式**：
   - `xxxFacade`：通常是 Dubbo 接口
   - `xxxService`：可能是本地服务或 Dubbo 服务
   - 查看导入的包：`import com.xxx.api.*`

3. **定位接口定义**：
   - 尝试查找接口文件：`find . -name "接口名.java"`
   - 读取接口方法签名

### SQL识别技巧

1. **查找Mapper调用**：
   ```java
   xxxMapper.selectXxx()
   xxxMapper.insertXxx()
   xxxMapper.updateXxx()
   xxxMapper.deleteXxx()
   ```

2. **定位Mapper文件**：
   ```bash
   # 查找Mapper接口
   find . -name "${MapperName}.java"

   # 查找Mapper XML（如果存在）
   find . -name "${MapperName}.xml"
   ```

3. **提取SQL语句**：
   - 从 XML 文件中提取 `<select>`、`<insert>`、`<update>`、`<delete>` 标签
   - 简化 SQL，移除不重要的条件和字段
   - 突出核心字段（主键、状态字段、时间字段等）

### 逻辑简化原则

1. **抓主干，略细节**：
   - 关注主要业务流程，忽略日志、参数转换等辅助代码
   - 只列出关键的条件判断，忽略简单的 null 检查

2. **避免啰嗦**：
   - 不要逐行翻译代码
   - 用业务语言描述，而不是技术实现细节
   - 合并相似的步骤

3. **突出重点**：
   - Dubbo 调用是重点，必须列出
   - SQL 操作是重点，必须列出
   - 复杂的业务判断是重点
   - 简单的 CRUD 可以一笔带过

## 错误处理

### 错误1：未找到目标类

```
❌ 错误：未找到类 UserService

请检查：
1. 类名是否正确
2. 类文件是否存在于 src/main/java 目录下

提示：可以使用完整类路径，如：
/xm:analyze-code-logic com.example.service.UserService.getUserInfo
```

### 错误2：未找到目标方法

```
❌ 错误：在 UserService 中未找到方法 getUserInfo

请检查：
1. 方法名是否正确（区分大小写）
2. 方法是否存在于该类中

可用方法列表：
- getUserById(Long id)
- getUserList(UserQuery query)
- saveUser(UserDTO user)
```

### 错误3：飞书文档上传失败

```
❌ 错误：飞书文档上传失败

临时文件已保存到：/tmp/code_analysis_1234567890.md
您可以手动查看分析结果。

可能的原因：
1. 飞书应用配置问题
2. 网络连接问题
3. 权限不足

请确保飞书应用具有 docx:document 权限。
```

## 使用示例

### 示例1：分析简单Service方法

```
User: /xm:analyze-code-logic

Claude: 请提供要分析的方法路径（格式：类名.方法名）

示例：
- UserService.getUserInfo
- com.example.service.OrderService.createOrder

User: UserService.getUserInfo

Claude:
🔍 正在定位目标类...
✅ 找到类文件：src/main/java/com/example/service/UserService.java

📖 正在分析方法逻辑...
- 方法名：getUserInfo
- 方法签名：public UserDTO getUserInfo(Long userId)
- 代码行数：28行

📊 分析结果：
- 识别到 1 个 Dubbo 调用
- 识别到 2 个 SQL 操作
- 核心流程包含 3 个步骤

📤 正在上传到飞书...

✅ 分析完成！文档已上传到飞书

📄 标题：方法逻辑分析：UserService.getUserInfo
🔗 链接：https://summerfarm.feishu.cn/docx/abc123
📁 位置：个人空间
```

### 示例2：分析复杂业务方法

```
User: /xm:analyze-code-logic

Claude: 请提供要分析的方法路径（格式：类名.方法名）

示例：
- UserService.getUserInfo
- com.example.service.OrderService.createOrder

User: OrderService.createOrder

Claude:
🔍 正在定位目标类...
✅ 找到类文件：src/main/java/com/example/service/OrderService.java

📖 正在分析方法逻辑...
- 方法名：createOrder
- 方法签名：public OrderDTO createOrder(CreateOrderRequest request)
- 代码行数：156行
- 发现 2 个重载方法，将分析主要版本

📊 分析结果：
- 识别到 5 个 Dubbo 调用（用户服务、商品服务、库存服务、优惠券服务、支付服务）
- 识别到 8 个 SQL 操作（订单表、订单明细表、库存锁定表等）
- 核心流程包含 10 个步骤
- 发现 4 个异常处理逻辑

📤 正在上传到飞书...

✅ 分析完成！文档已上传到飞书

📄 标题：方法逻辑分析：OrderService.createOrder
🔗 链接：https://summerfarm.feishu.cn/docx/xyz789
📁 位置：个人空间

分析摘要：
该方法实现了完整的订单创建流程，涉及多个外部服务调用和数据库事务操作。
建议重点关注分布式事务的一致性问题。
```

### 示例3：处理错误情况

```
User: /xm:analyze-code-logic

Claude: 请提供要分析的方法路径（格式：类名.方法名）

示例：
- UserService.getUserInfo
- com.example.service.OrderService.createOrder

User: NonExistentService.someMethod

Claude:
🔍 正在定位目标类...
❌ 错误：未找到类 NonExistentService

请检查：
1. 类名是否正确
2. 类文件是否存在于 src/main/java 目录下

提示：您可以使用以下命令查找类：
find . -name "*.java" -type f | grep -i "service"
```

## 注意事项

1. **分析范围限制**：
   - 仅分析指定方法本身，不递归分析调用链
   - 对于调用的其他方法，仅列出方法名，不深入分析

2. **代码准确性**：
   - 分析基于静态代码分析，不执行代码
   - 动态行为（如反射调用）可能无法识别

3. **SQL提取限制**：
   - 如果使用动态SQL或复杂的MyBatis功能，可能无法完整提取
   - 优先提取核心查询条件和字段

4. **文档位置**：
   - 文档创建在飞书个人空间
   - 可以手动移动到知识库或文件夹

5. **临时文件清理**：
   - 上传成功后自动删除临时文件
   - 上传失败时保留临时文件供手动查看

## 常见问题

### Q1：如何分析重载方法？

A：默认分析所有重载版本，在报告中分别列出。如果只想分析特定版本，请提供更详细的信息。

### Q2：能否分析Controller或其他类型的方法？

A：可以。本命令支持分析任何Java方法，不限于Service层。

### Q3：如何处理没有Dubbo调用的方法？

A：报告中会显示"无Dubbo调用"，只分析其他逻辑。

### Q4：SQL提取不完整怎么办？

A：命令会尽力提取SQL，但对于动态SQL可能不完整。您可以手动编辑飞书文档补充。

### Q5：可以批量分析多个方法吗？

A：当前版本仅支持单个方法分析。如需批量分析，请多次调用命令。

---

**命令创建时间**：2025-12-24
**命令版本**：v1.0
