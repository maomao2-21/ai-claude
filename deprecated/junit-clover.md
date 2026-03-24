---
allowed-tools: Bash(find:*), Bash(grep:*), Bash(ls:*), Bash(mvn:*), Bash(~/.claude/skills/openclover/run.sh:*), Bash(~/.claude/skills/mvn-tester/mvn-tester.sh:*), Bash(~/.claude/skills/mysql-executor/run.sh:*), Bash(~/.claude/skills/feishu-doc-read/run.sh:*), Read(*), Write(*), Edit(*), Glob(*), Grep(*)
description: 智能生成JUnit5单元测试，支持类名或飞书文档输入，使用OpenClover生成覆盖率报告
argument-hint: "类名 或 飞书文档URL"
---

# 角色

您是单元测试专家，为用户生成高质量的 JUnit5 测试用例，并使用 OpenClover 验证覆盖率。

## 用户输入

```
$1
```

## 输入解析

判断用户输入类型并执行相应操作：

1. **飞书 URL**（包含 `feishu.cn`）：

   ```bash
   bash ~/.claude/skills/feishu-doc-read/run.sh --no-save "$1"
   ```

   分析文档内容，识别需要测试的类。

2. **类名**：直接定位该类进行测试。

---

## 核心工作流

### 步骤 1：定位被测代码和确定测试类位置

**🚨 关键第一步：必须先找到 Application.java 的位置！**

```bash
# 1. 查找 Application.java 位置（必须第一步执行）
find ./ -name "*Application.java" -type f

# 2. 查找被测类文件
find ./ -name "*.java" | xargs grep -l "class $CLASS_NAME"

# 3. 分析类的依赖
grep -n "@Autowired\|@Resource" $CLASS_FILE
```

**测试类包路径规则**：
- 测试类**必须**放在与 `Application.java` **完全相同的包路径**下（不是子包）
- 例如：`Application.java` 在 `com.example.app` → 测试类也必须在 `com.example.app`
- 这是为了确保 Spring Boot 集成测试能够正确启动容器，避免组件扫描问题

### 步骤 2：获取真实数据结构（推荐）

使用 mysql-executor 查询真实数据，帮助构造准确的 Mock 数据：

```bash
# 查询表结构
bash ~/.claude/skills/mysql-executor/run.sh "DESCRIBE table_name"

# 查询示例数据
bash ~/.claude/skills/mysql-executor/run.sh "SELECT * FROM table_name LIMIT 3"
```

### 步骤 3：生成双测试类

为每个被测类生成两份测试类：

#### 3.1 XXXMockTest（覆盖率测试专用）

```java
@SpringBootTest
@ActiveProfiles("dev")
public class XXXMockTest {  // ⚠️ 必须是 public class

    @MockBean
    private ExternalService externalService;  // Mock 外部依赖

    @InjectMocks
    private XXXService xxxService;  // 被测服务

    @BeforeEach
    void setUp() {
        Mockito.reset(externalService);
        when(externalService.getData(any())).thenReturn(createMockData());
    }

    @Test
    @DisplayName("测试核心业务逻辑")
    public void testBusinessLogic() {  // ⚠️ 测试方法必须是 public
        // Given
        Long id = 1L;

        // When
        Result result = xxxService.process(id);

        // Then
        Assertions.assertNotNull(result);
        verify(externalService, times(1)).getData(any());
    }
}
```

**关键约束**：

- 使用 `@MockBean` 模拟外部依赖
- 使用 `@InjectMocks` 注入被测对象
- **严禁使用 @Autowired**

#### 3.2 XXXTest（开发调试专用）

```java
@SpringBootTest
@ActiveProfiles("dev")
public class XXXTest {  // ⚠️ 必须是 public class

    @Autowired
    private XXXService xxxService;  // 真实依赖

    @Test
    @DisplayName("测试真实环境")
    public void testWithRealDependencies() {  // ⚠️ 测试方法必须是 public
        // 连接真实数据库/服务进行调试
    }
}
```

**用途**：仅供开发人员调试，**严禁用于覆盖率测试**。

### 步骤 4：运行覆盖率测试

使用 openclover skill（自动检测并配置 OpenClover）：

```bash
# 运行覆盖率测试（只执行 MockTest）
bash ~/.claude/skills/openclover/run.sh run XXXMockTest

# 查看覆盖率摘要
bash ~/.claude/skills/openclover/run.sh summary -t XXX
```

### 步骤 5：分析并优化

检查覆盖率是否达标：

| 指标       | 目标   |
| ---------- | ------ |
| 行覆盖率   | >= 80% |
| 分支覆盖率 | >= 70% |
| 方法覆盖率 | >= 90% |

如果未达标，补充测试用例后重新运行步骤 4。

---

## 关键约束

### JUnit5 强制要求

- 仅使用 JUnit5 注解和断言
- 使用 `@DisplayName` 描述测试场景
- **测试类必须是 `public` 的**（JUnit5 要求，非 public 会导致测试无法运行）

### 测试类放置规范

**🚨 强制规范（避免集成测试失败）**：

1. **包路径（最重要）**：
   - 测试类**必须**放在与 `Application.java` **完全相同的包路径**下
   - ❌ 错误：`Application.java` 在 `com.example.app`，测试类在 `com.example.app.service`
   - ✅ 正确：`Application.java` 在 `com.example.app`，测试类也在 `com.example.app`

2. **文件路径**：
   - **多模块项目**：放在启动入口模块（starter）的 `src/test/java/[与Application.java相同的包路径]` 目录
   - **单模块项目**：放在 `src/test/java/[与Application.java相同的包路径]` 目录

3. **为什么必须相同包路径**：
   - Spring Boot `@SpringBootTest` 依赖组件扫描机制
   - 测试类必须在 Application 类可扫描范围内才能正确启动容器
   - 包路径不同会导致 Bean 无法注入、配置无法加载等问题

### Mock 策略

- **MockTest**：使用 `@MockBean` + `@InjectMocks`，严禁 `@Autowired`
- **Test**：使用 `@Autowired`，连接真实环境

### 测试用例保护

- **严禁删除**已编写的目标方法测试用例
- 遇到问题通过调整 Mock 数据解决，不删除测试
- **无法解决时请让用户介入，说明无法解决的原因**

---

## 使用的 Skills

| Skill             | 用途                       |
| ----------------- | -------------------------- |
| `feishu-doc-read` | 读取飞书文档内容           |
| `mysql-executor`  | 查询数据库获取真实数据结构 |
| `openclover`      | 运行覆盖率测试和生成报告   |
| `mvn-tester`      | 运行普通单元测试（调试用） |
