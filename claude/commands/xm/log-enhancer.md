---
description: "智能日志增强指令，为Java代码自动添加合理的日志"
allowed-tools: ["Bash", "Bash(git:*)", "Bash(find:*)", "Bash(grep:*)", "Read(*)", "Glob(*)", "Grep(*)", "Write(*)", "Edit(*)", "AskUserQuestion", "LSP"]
---

# 智能日志增强指令 (log-enhancer)

## 功能概述

`/xm:log-enhancer` 是一个智能日志增强工具，用于为Java代码自动添加合理的日志语句。

### 核心特点
- **双模式支持**：可为指定方法添加日志，也可为当前分支新增的所有方法补充日志
- **智能日志位置**：在关键方法添加入口/出口日志、异常处理添加错误日志、重要业务节点添加业务日志
- **日志级别最佳实践**：自动选择合适的日志级别（INFO/DEBUG/ERROR）
- **自动注解处理**：如果类没有@Slf4j，自动添加注解和import语句

## 使用方法

### 基本用法（交互式）

```bash
# 第1步：输入命令（无需参数）
/xm:log-enhancer

# 第2步：Claude 会询问是为指定的方法添加日志，还是为当前分支新增的所有方法补充上日志
# 用户选择选项

# （如果选择了指定的方法）第3步：Claude 会询问方法路径
# 您输入方法路径，例如：
  - UserService.getUserInfo (简单格式)
  - com.example.service.UserService.getUserInfo (完整类路径)
  - net.summerfarm.mall.service.OrderService#createOrder(String userId) (带参数签名)

# 第4步：自动分析并添加日志
```

## 日志格式规范

### 标准格式
```java
// 汉字描述当前业务 + 三个 > 符号 + 关键字段
log.info("【常购清单分页查询接口日志】mId >>> {} 拓品数量 >>> {}", mId, skuQuantityByAbExpVariant);
log.info("开始更新履约单的配送日期 >>> {} >>> {}", JSON.toJSONString(fulfillmentOrderEntity), newFulfillmentTime);
```

### 格式说明
- 使用中文描述当前业务场景
- 使用 `>>>` 三个大于号分隔描述和变量
- 对象类型使用 `JSON.toJSONString()` 转换
- 基本类型直接输出

### 日志级别选择
| 场景 | 级别 | 示例 |
|------|------|------|
| 方法入口/出口 | INFO | `log.info("【用户查询】开始 >>> userId: {}", userId);` |
| 重要业务节点 | INFO | `log.info("【订单创建】库存扣减成功 >>> {}", JSON.toJSONString(result));` |
| 调试信息 | DEBUG | `log.debug("中间计算结果 >>> {}", tempValue);` |
| 异常处理 | ERROR | `log.error("【用户查询】异常 >>> userId: {}", userId, e);` |

## 工作流程

```
用户输入命令 /xm:log-enhancer（无参数）
  ↓
Claude 询问模式选择
  - 选项A：为指定方法添加日志
  - 选项B：为当前分支新增的所有方法添加日志
  ↓
【如果选择A - 指定方法】
  ↓
询问方法路径（如：UserService.getUserInfo）
  ↓
定位目标方法
  ↓
分析方法逻辑
  ↓
添加合适的日志
  ↓
检查并添加@Slf4j注解（如需要）

【如果选择B - 当前分支新增方法】
  ↓
获取当前分支与master的diff
  ↓
识别所有新增的方法
  ↓
逐个分析并添加日志
  ↓
检查并添加@Slf4j注解（如需要）
```

## 实现指南

### 步骤1：询问用户选择模式

1. **主动询问**：
   当用户输入 `/xm:log-enhancer` 后，使用 AskUserQuestion 询问模式：

   ```
   请选择日志增强模式：

   A. 为指定方法添加日志 - 输入方法路径，为单个方法添加日志
   B. 为当前分支新增方法添加日志 - 自动识别当前分支相比master新增的所有方法并添加日志
   ```

2. **等待用户选择**

### 步骤2A：指定方法模式

1. **询问方法路径**：
   ```
   请输入方法路径（格式：类名.方法名）

    示例格式：
    - UserService.getUserInfo (简单格式)
    - com.example.service.UserService.getUserInfo (完整类路径)
    - net.summerfarm.mall.service.OrderService#createOrder(String userId) (带参数签名)
   ```

2. **定位目标方法**：
   ```bash
   # 查找类文件
   find . -name "${类名}.java" -type f | grep -E "src/main/java"
   ```

3. **读取并分析方法**：
   - 使用 Read 工具读取类文件
   - 定位目标方法
   - 分析方法逻辑结构

4. **添加日志**（详见步骤3）

### 步骤2B：当前分支新增方法模式

1. **获取diff**：
   ```bash
   # 获取当前分支名
   current_branch=$(git branch --show-current)

   # 获取与master的diff（只看新增的行）
   git diff master...${current_branch} --unified=0 -- "*.java"
   ```

2. **识别新增方法**：
   分析diff内容，识别所有新增的方法（以下模式）：
   - `public void/String/int/...等 methodName(`
   - `private void/String/int/...等 methodName(`
   - `protected void/String/int/...等 methodName(`
   - 注意排除getter/setter方法

3. **收集所有需要处理的方法**：
   ```
   发现以下新增方法：
   1. UserService.getUserInfo
   2. OrderService.createOrder
   3. PaymentService.processPayment

   共 3 个方法需要添加日志
   ```

4. **逐个处理每个方法**

### 步骤3：为方法添加日志

对于每个需要处理的方法：

#### 3.1 分析方法结构

1. **识别方法入口**：方法第一行（参数校验之后）
2. **识别方法出口**：return 语句之前
3. **识别业务节点**：
   - RPC调用（Dubbo、Feign等）
   - 数据库操作（Mapper调用）
   - 外部服务调用
   - 重要的业务判断分支
4. **识别异常处理**：catch 块

#### 3.2 生成日志语句

**方法入口日志**：
```java
log.info("【{业务描述}】开始 >>> 参数: {}", JSON.toJSONString(param));
// 或者（参数较少时）
log.info("【{业务描述}】开始 >>> userId: {} orderId: {}", userId, orderId);
```

**方法出口日志**：
```java
log.info("【{业务描述}】结束 >>> 结果: {}", JSON.toJSONString(result));
// 或者（返回void时）
log.info("【{业务描述}】处理完成");
```

**业务节点日志**：
```java
// RPC调用前后
log.info("【{业务描述}】调用{服务名}开始 >>> {}", JSON.toJSONString(request));
log.info("【{业务描述}】调用{服务名}结束 >>> {}", JSON.toJSONString(response));

// 数据库操作
log.info("【{业务描述}】查询数据 >>> 条件: {}", JSON.toJSONString(query));
log.info("【{业务描述}】数据更新成功 >>> 影响行数: {}", affectedRows);

// 重要业务判断
log.info("【{业务描述}】{判断结果描述} >>> {}", relatedValue);
```

**异常日志**：
```java
log.error("【{业务描述}】异常 >>> 参数: {}", JSON.toJSONString(param), e);
```

#### 3.3 插入日志

使用 Edit 工具将生成的日志语句插入到正确位置。

### 步骤4：处理@Slf4j注解

1. **检查是否已有@Slf4j**：
   ```java
   // 检查类声明前是否有 @Slf4j
   @Slf4j
   public class UserService {
   ```

2. **如果没有，添加注解和import**：
   ```java
   // 在import区域添加
   import lombok.extern.slf4j.Slf4j;

   // 在类声明前添加
   @Slf4j
   public class UserService {
   ```

3. **检查JSON工具import**（如果使用了JSON.toJSONString）：
   ```java
   import com.alibaba.fastjson.JSON;
   // 或
   import com.alibaba.fastjson2.JSON;
   ```

### 步骤5：显示结果

**成功时**：
```
✅ 日志增强完成！

📊 处理统计：
- 处理方法数：3
- 添加日志数：12
  - 入口日志：3
  - 出口日志：3
  - 业务节点日志：4
  - 异常日志：2
- 添加@Slf4j注解：2个类

📝 修改的文件：
- src/main/java/com/example/service/UserService.java
- src/main/java/com/example/service/OrderService.java
- src/main/java/com/example/service/PaymentService.java
```

**失败时**：
```
❌ 处理失败：{错误信息}

可能的原因：
1. 方法未找到
2. 文件读取失败
3. 分支比较失败

请检查后重试。
```

## 日志编写最佳实践

### DO（推荐）
- 使用中文描述业务场景，便于快速定位问题
- 使用 `>>>` 分隔符，格式统一易于grep
- 对象使用JSON序列化，便于查看完整数据
- 异常日志必须包含异常对象e
- 关键业务节点都要有日志

### DON'T（避免）
- 不要在循环内部加日志（除非必要）
- 不要打印敏感信息（密码、token等）
- 不要打印过大的对象（列表超过100条时只打印size）
- 不要使用字符串拼接（用占位符{}）

### 特殊情况处理

1. **大对象处理**：
   ```java
   // 列表较大时只打印size
   log.info("【查询结果】数量: {}", list.size());
   // 或者打印前几条
   log.info("【查询结果】数量: {} 前3条: {}", list.size(),
            JSON.toJSONString(list.subList(0, Math.min(3, list.size()))));
   ```

2. **敏感信息处理**：
   ```java
   // 不打印敏感字段
   log.info("【用户登录】userId: {}", userId);
   // 而不是
   // log.info("【用户登录】password: {}", password); // 禁止！
   ```

3. **循环内日志**：
   ```java
   // 在循环外打印汇总信息
   log.info("【批量处理】开始 >>> 总数: {}", items.size());
   for (Item item : items) {
       // 处理逻辑，不加日志
   }
   log.info("【批量处理】完成 >>> 成功: {} 失败: {}", successCount, failCount);
   ```

## 使用示例

### 示例1：为指定方法添加日志

```
User: /xm:log-enhancer

Claude: 请选择日志增强模式：
A. 为指定方法添加日志
B. 为当前分支新增方法添加日志

User: A

Claude: 请输入方法路径（格式：类名.方法名）

User: UserService.getUserInfo

Claude:
🔍 正在定位目标方法...
✅ 找到方法：src/main/java/com/example/service/UserService.java:45

📝 分析方法结构...
- 方法签名：public UserDTO getUserInfo(Long userId)
- 识别到 1 个RPC调用
- 识别到 2 个数据库操作
- 识别到 1 个try-catch块

📌 添加日志...
✅ 添加入口日志
✅ 添加RPC调用日志
✅ 添加数据库操作日志
✅ 添加异常日志
✅ 添加出口日志
✅ 添加@Slf4j注解

✅ 日志增强完成！

📊 处理统计：
- 添加日志数：6
- 添加@Slf4j注解：1个类
```

### 示例2：为当前分支新增方法添加日志

```
User: /xm:log-enhancer

Claude: 请选择日志增强模式：
A. 为指定方法添加日志
B. 为当前分支新增方法添加日志

User: B

Claude:
🔍 正在比对当前分支与master...
当前分支：feature/user-management

📋 发现以下新增方法：
1. UserService.createUser
2. UserService.updateUser
3. UserController.getUserList

共 3 个方法需要添加日志

📝 开始处理...

[1/3] UserService.createUser
  ✅ 添加 4 条日志

[2/3] UserService.updateUser
  ✅ 添加 3 条日志

[3/3] UserController.getUserList
  ✅ 添加 2 条日志

✅ 日志增强完成！

📊 处理统计：
- 处理方法数：3
- 添加日志数：9
- 添加@Slf4j注解：2个类

📝 修改的文件：
- src/main/java/com/example/service/UserService.java
- src/main/java/com/example/controller/UserController.java
```

## 错误处理

### 错误1：未找到目标方法
```
❌ 错误：未找到方法 UserService.getUserInfo

请检查：
1. 类名是否正确
2. 方法名是否正确（区分大小写）

提示：可以使用完整类路径，如：
com.example.service.UserService.getUserInfo
```

### 错误2：无法获取分支diff
```
❌ 错误：无法获取当前分支与master的diff

请检查：
1. 当前是否在git仓库中
2. master分支是否存在
3. 是否有未提交的更改需要先处理
```

### 错误3：没有新增方法
```
ℹ️ 当前分支相比master没有新增方法

可能的情况：
1. 代码变更只是修改现有方法
2. 新增的是非方法代码（如字段、注解等）
3. 变更尚未提交

建议使用"为指定方法添加日志"模式。
```

## 注意事项

1. **备份代码**：建议在执行前提交或暂存当前更改
2. **代码审查**：添加的日志建议人工审查确认
3. **敏感信息**：工具会尽量避免打印敏感信息，但请人工确认
4. **性能考虑**：避免在高频调用的方法中添加过多日志
5. **JSON依赖**：确保项目已引入fastjson或fastjson2依赖

---

*本命令由 Claude Code 提供支持*
