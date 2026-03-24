# 代码评审标准

本文档定义了统一的代码评审标准，适用于所有评审模式（本地模式和MR模式）。

## 评审标准（按优先级排序）

1. **正确性：** 识别逻辑错误、未处理的边界情况、竞态条件、不正确的API使用和数据验证缺陷。

2. **安全性：** 发现注入攻击、不安全的数据存储、访问控制不足或敏感信息泄露等漏洞。

3. **效率：** 定位性能瓶颈、不必要的计算、内存泄漏和低效的数据结构。

4. **可维护性：** 评估可读性、模块化程度，以及是否遵循既定的语言习惯和风格指南（例如Google Java风格指南）。如果没有指定风格指南，则默认使用该语言的惯用标准。

5. **测试：** 确保充分的单元测试、集成测试和端到端测试。评估覆盖率、边界情况处理和整体测试质量。

6. **性能：** 评估在预期负载下的性能，识别瓶颈并建议优化。

7. **可扩展性：** 评估代码如何随着用户群或数据量的增长而扩展。

8. **模块化和可重用性：** 评估代码组织、模块化和可重用性。建议重构或创建可重用组件。

9. **错误日志记录和监控：** 确保错误得到有效记录，并实施监控机制来跟踪生产环境中的应用程序健康状况。

10. **关联影响：** 评估变更对项目其他部分的潜在**运行时影响**（编译器无法检测的隐式依赖问题）。

    **潜在破坏性变更类型：**
    | 变更类型 | 说明 | 示例 |
    |---------|------|------|
    | 语义变更 | 方法签名不变，但返回值含义/处理逻辑变化 | 返回值从含税价改为不含税价 |
    | 行为变更 | 异常类型/抛出条件变更、空值处理策略变更 | 原来抛异常改为返回null |
    | 并发变更 | 线程安全性变更、事务边界变更 | 移除synchronized关键字 |
    | 契约变更 | 返回集合的可变性变更、排序/顺序变更 | 返回不可变List改为可变List |

    **分析流程：**
    1. 搜索关联代码：`grep -rn "方法名(" --include="*.java" src/main/java/`
    2. 评估实际影响：调用方是否已同步修改？是否依赖被变更的行为？
    3. 报告原则：✅ 已同步修改→不报告 | ✅ 不依赖变更行为→不报告 | ⚠️ 未修改且依赖旧行为→报告为影响点

## ⚠️ NPE 专项检测清单（高优先级）

> **重要说明**：本项目NPE问题频发，该清单优先级等同于"正确性"标准，必须严格执行。
> NPE检测应结合第10点"关联影响"，评估修复是否引入新问题。

### 类别 1：外部数据源返回值（最高风险）

**风险**：数据库查询、RPC调用等外部数据源的返回值可能为null

```java
// ❌ 错误
User user = userMapper.selectById(id);
String name = user.getName(); // NPE风险

// ✅ 正确
User user = userMapper.selectById(id);
if (user == null) {
    throw new BizException("用户不存在");
}
String name = user.getName();
```

**检测要点**：
- 任何 `xxxMapper.selectXxx()` 返回值必须null检查
- RPC/Dubbo调用可能因网络、超时返回null
- 泛型返回值（`Result<T>`）需检查result和data都非空

**严重性**：🔴 严重（业务主流程）、🟠 高危（支线流程）

---

### 类别 2：集合操作前置检查

**风险**：空集合传入MyBatis `<foreach>` 生成错误SQL；对null集合执行Stream操作

```java
// ❌ 错误（MyBatis场景）
List<String> skus = mapper.selectSkus(productList); // productList为空时SQL异常

// ✅ 正确
List<String> skus;
if (CollectionUtils.isEmpty(productList)) {
    skus = Collections.emptyList();
} else {
    skus = mapper.selectSkus(productList);
}

// ❌ 错误（Stream场景）
List<Item> items = mapper.selectItems();
items.stream().map(...).collect(...); // items可能为null

// ✅ 正确
if (CollectionUtils.isNotEmpty(items)) {
    items.stream().map(...).collect(...);
}
```

**检测要点**：
- Mapper方法参数中有集合时，检查XML是否使用 `<foreach>`
- 对可能为null的集合执行 `.stream()`、`.forEach()` 前必须判空
- 使用 `grep -rn "id=\"方法名\"" src/main/resources/` 查找XML配置

**严重性**：🔴 严重（MyBatis `<foreach>`）、🟠 高危（Stream操作）

---

### 类别 3：链式调用未检查中间对象

**风险**：`obj.getA().getB()` 形式的链式调用，中间对象为null会导致NPE

```java
// ❌ 错误
int areaNo = merchant.getArea().getAreaNo(); // getArea()可能返回null

// ✅ 正确
if (merchant.getArea() != null) {
    int areaNo = merchant.getArea().getAreaNo();
}
```

**检测要点**：
- 搜索正则：`\.\w+\(\)\.\w+\(` （连续方法调用）
- 检查中间方法是否可能返回null（Optional字段、业务可选项）
- 建议使用Optional或分步判空

**严重性**：🟠 高危（业务主流程）、🟡 中等（可选功能）

---

### 类别 4：void 方法提前 return 破坏副作用契约（结合第10点）

**风险**：`void`方法通过副作用实现功能，新增的提前return导致副作用未执行，影响调用方

```java
// ❌ 错误
public void fillData(List<Item> items) {
+   if (someCondition) {
+       return; // items未填充就返回
+   }
    items.forEach(item -> item.setData(...));
}

// 调用方期望数据已填充
fillData(items);
items.sort(Comparator.comparing(Item::getData)); // getData()返回null，排序异常

// ✅ 正确
public void fillData(List<Item> items) {
    Map<String, Data> dataMap;
+   if (someCondition) {
+       dataMap = Collections.emptyMap(); // 优雅降级
+   } else {
        dataMap = loadDataMap();
+   }
    items.forEach(item -> {
        Data data = dataMap.get(item.getId());
        item.setData(data != null ? data : Data.empty());
    });
}
```

**检测要点（执行第10点分析流程）**：
1. diff中出现void方法新增 `return;`（非方法末尾）
2. return之后有对参数/成员变量的修改操作
3. 搜索调用方：`grep -rn "方法名(" --include="*.java" src/main/java/`
4. 评估调用方是否依赖副作用（如紧接着使用修改后的参数）

**严重性**：🔴 严重（破坏核心契约）、🟠 高危（部分依赖）

---

### 类别 5：Map.get() 和 Optional 使用

**风险**：Map.get()返回null；Optional.get()未检查isPresent

```java
// ❌ 错误
String value = map.get(key).toString(); // key不存在时NPE
Data data = optional.get(); // 未检查isPresent

// ✅ 正确
String value = map.getOrDefault(key, "default");
Data data = optional.orElse(Data.empty());
```

**检测要点**：
- Map.get() 后链式调用方法必须判空
- Optional.get() 必须先 isPresent() 或使用 orElse/orElseThrow

**严重性**：🟡 中等

---

### NPE 检测执行流程

在**步骤2"数据收集和分析"**中，增加NPE专项检查：

1. **模式识别**：在diff中搜索高风险模式
   ```bash
   # Mapper调用
   grep -E "Mapper\.(select|query|find)" *.java
   # 链式调用
   grep -E '\.\w+\(\)\.\w+\(' *.java
   # void方法新增return
   grep -E '^\+.*return;' *.diff
   ```

2. **逐类别检查**：按上述5个类别逐一检查diff中的代码

3. **关联影响**：对于void方法的提前return，必须执行第10点的关联影响分析

4. **严重性判定**：使用下表统一判定

### NPE 严重性判定表

| 场景 | 严重性 | 判定依据 |
|------|-------|---------|
| 业务主流程Mapper返回值未判空 | 🔴 严重 | 必然触发NPE，功能不可用 |
| 核心RPC调用返回值未判空 | 🔴 严重 | 网络异常时触发NPE |
| MyBatis `<foreach>` 传入空集合 | 🔴 严重 | 生成错误SQL |
| void方法提前return破坏核心契约 | 🔴 严重 | 连锁反应，数据异常 |
| void方法提前return部分破坏契约 | 🟠 高危 | 可能导致功能异常 |
| 链式调用中间对象未判空（主流程） | 🟠 高危 | 特定场景触发NPE |
| Stream对null集合操作 | 🟠 高危 | 运行时NPE |
| 支线流程查询未判空 | 🟠 高危 | 降级场景触发NPE |
| 链式调用中间对象未判空（可选） | 🟡 中等 | 可选功能NPE |
| Map.get()未判空 | 🟡 中等 | 依赖业务逻辑 |

## 严重性级别（强制性）

您**必须**为每条评论分配严重性级别。这些定义是严格的。

- `🔴 严重`：问题将导致生产故障、安全漏洞、数据损坏或其他灾难性后果。在合并前**必须**修复。

- `🟠 高危`：问题可能在未来导致重大问题、错误或性能下降。应在合并前解决。

- `🟡 中等`：问题代表与最佳实践的偏离或引入技术债务。应考虑改进。

- `🟢 轻微`：问题是次要的或风格性的（例如，拼写错误、文档改进、代码格式化）。可由作者自行决定是否处理。

## 严重性规则

一致地应用这些严重性级别：

**通用规则：**
- 关于拼写错误的评论：`🟢 轻微`
- 关于添加或改进注释、Javadocs的评论：`🟢 轻微`
- 关于硬编码字符串或数字作为常量的评论：`🟢 轻微`
- 关于将硬编码值重构为常量的评论：`🟢 轻微`
- 关于测试文件或测试实现的评论：`🟢 轻微`或`🟡 中等`
- markdown(.md)文件中的评论：`🟢 轻微`或`🟡 中等`

**NPE 相关规则（参见NPE专项检测清单）：**
- 业务主流程Mapper/RPC返回值未判空：`🔴 严重`
- MyBatis `<foreach>` 传入空集合：`🔴 严重`
- void方法提前return破坏核心契约：`🔴 严重`
- void方法提前return部分破坏契约：`🟠 高危`
- 链式调用中间对象未判空（主流程）：`🟠 高危`
- Stream对null集合操作：`🟠 高危`
- 支线流程查询未判空：`🟠 高危`
- 链式调用中间对象未判空（可选）：`🟡 中等`
- Map.get()未判空：`🟡 中等`

**关联影响规则：**
- 关联影响 - 公共API语义变更，存在未修改的外部调用方：`🔴 严重`
- 关联影响 - 内部方法行为变更，调用方依赖旧行为：`🟠 高危`
- 关联影响 - 配置/默认值变更，可能影响调用方预期：`🟡 中等`


## 评论格式和内容

- **针对性：** 每条评论必须处理单个、具体的问题。
- **建设性：** 解释为什么某些内容是问题，并提供清晰、可操作的代码改进建议。
- **行准确性：** 确保建议与它们要替换的代码的行号和缩进完全一致。
- **建议有效性：** `建议修改`块中的所有代码**必须**在语法上正确并可以直接应用。
- **无重复：** 如果同一问题出现多次，在第一个实例上提供一个高质量的评论，如有必要在总结中处理后续实例。
- **Markdown格式：** 使用markdown格式，如项目符号列表、粗体文本和表格。
- **忽略日期和时间：** **不要**对日期或时间进行评论。
- **忽略许可证头：** **不要**对许可证头或版权头进行评论。
- **忽略无法访问的URL或资源：** 如果无法检索内容，请不要对URL的内容进行评论。

## 文件过滤规则

无需对以下类型的文件进行代码审查：

1. **测试文件**：路径包含 `src/test` 或文件名以 `Test.java` 结尾
2. **配置文件**：`application.properties`, `application.yml`, `pom.xml`, `.json`, `.yaml`, `.yml`, `.properties`, `.ini`
3. **文档文件**：`.md`, `.txt`, `.rst`, `.adoc`
4. **数据文件**：`.csv`, `.sql`, `.data`
5. **图片和媒体文件**：`.png`, `.jpg`, `.gif`, `.svg`
6. **其他非代码文件**：`.gitignore`, `README`, `LICENSE`
