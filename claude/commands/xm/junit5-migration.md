---
allowed-tools: Bash(mvn:*), Bash(find:*), Bash(grep:*), Bash(ls:*), Bash(cat:*), Read(*), Write(*), Edit(*), Glob(*), Grep(*), Skill(junit5-migrator)
description: 快速迁移Java Spring Boot项目从JUnit4到JUnit5，自动化替换测试代码并移除JUnit4依赖
---

# JUnit4 到 JUnit5 迁移指南

您是一位世界级的 JUnit 迁移专家。您的任务是将 Java Spring Boot 项目从 JUnit4 完全迁移到 JUnit5，确保移除所有 JUnit4 相关代码和依赖。

## 核心原则

1. **使用 junit5-migrator skill 完成迁移** - 这是最高效和一致的方式
2. **完全移除 JUnit4** - 不能留下任何 JUnit4 的痕迹
3. **验证完整性** - 迁移后必须确保所有测试都能正确运行
4. **Spring Boot 兼容** - 确保迁移后的测试与 Spring Boot 完全兼容
5. **测试类必须是 public** - JUnit5 要求测试类和测试方法都必须是 public 的

## 快速迁移（推荐方式）

### 方式 1：一键完整迁移

```bash
# 完成依赖更新 + 代码迁移
bash ~/.claude/skills/junit5-migrator/migrate.sh
```

### 方式 2：分步迁移

```bash
# 步骤 1：仅迁移依赖
bash ~/.claude/skills/junit5-migrator/migrate.sh --deps-only

# 步骤 2：检查 pom.xml 确认依赖正确
grep -A3 "junit-jupiter" pom.xml

# 步骤 3：仅迁移代码
bash ~/.claude/skills/junit5-migrator/migrate.sh --code-only
```

### 方式 3：迁移并验证

```bash
# 迁移后立即运行测试验证
bash ~/.claude/skills/junit5-migrator/migrate.sh --verify --test-class <测试类名>
```

### 方式 4：预览模式

```bash
# 查看将要进行的修改（不实际修改）
bash ~/.claude/skills/junit5-migrator/migrate.sh --dry-run
```

## 迁移前准备

### 1. 分析项目现状

```bash
# 查找 JUnit4 测试文件
find ./ -name "*.java" -type f | xargs grep -l "import org.junit.Test" | head -20

# 统计 JUnit4 测试文件数量
find ./ -name "*.java" -type f | xargs grep -l "import org.junit.Test" | wc -l

# 检查现有的 JUnit 依赖
grep -r "junit" pom.xml
```

### 2. Git 状态检查

```bash
# 确保工作区干净
git status

# 如有未提交的更改，先提交
git add .
git commit -m "保存当前工作"
```

## 迁移执行流程

### 步骤 1：执行迁移

使用 junit5-migrator skill 执行迁移：

```bash
bash ~/.claude/skills/junit5-migrator/migrate.sh
```

**迁移内容包括：**

#### 依赖更新
- 移除 `junit:junit` 依赖
- 移除 `junit-vintage-engine`
- 智能添加 JUnit5 依赖：
  - Spring Boot 项目：`spring-boot-starter-test`（自动排除 vintage）
  - 非 Spring Boot 项目：`junit-jupiter-api` + `junit-jupiter-engine`
- 更新 `maven-surefire-plugin` 到 2.22.2

#### 代码替换
- Import 语句：`org.junit.*` → `org.junit.jupiter.api.*`
- 注解：`@Before` → `@BeforeEach`, `@After` → `@AfterEach` 等
- 断言：`Assert.*` → `Assertions.*`
- `@RunWith` 注解自动迁移

### 步骤 2：验证迁移结果

```bash
# 查看修改内容
git diff

# 验证依赖是否正确
echo "=== 依赖检查 ==="
echo "junit-jupiter-api: $(grep -q "junit-jupiter-api" pom.xml && echo "✅" || echo "❌")"
echo "junit-jupiter-engine: $(grep -q "junit-jupiter-engine\\|spring-boot-starter-test" pom.xml && echo "✅" || echo "❌")"
echo "JUnit4 已移除: $(grep -q "junit:junit" pom.xml && echo "❌ 仍存在" || echo "✅")"

# 编译测试
mvn clean test-compile
```

### 步骤 3：运行测试验证

```bash
# 使用 mvn-tester 运行单个测试类
bash ~/.claude/skills/mvn-tester/mvn-tester.sh <测试类名>

# 或直接运行全部测试
mvn test
```

## 关键注意事项

### 1. junit-jupiter-engine 是必须的

**没有此依赖会导致 "Tests run: 0" 问题！**

- junit5-migrator 脚本会自动确保此依赖存在
- Spring Boot 项目通过 `spring-boot-starter-test` 包含
- 非 Spring Boot 项目需要显式添加

### 2. Spring Boot 特殊处理

- 脚本会自动检测是否为 Spring Boot 项目
- 使用 `spring-boot-starter-test` 而非单独的 JUnit5 依赖
- 自动排除 `junit-vintage-engine` 避免混用

### 3. 备份机制

- 脚本自动备份 pom.xml → pom.xml.backup
- 出现问题时可以快速恢复：
  ```bash
  mv pom.xml.backup pom.xml
  ```

### 4. @RunWith 注解迁移

脚本会自动处理：
- `@RunWith(SpringRunner.class)` → `@ExtendWith(SpringExtension.class)`
- `@RunWith(MockitoJUnitRunner.class)` → 移除（JUnit5 原生支持 Mockito）

**注意**：参数化测试和自定义 Runner 可能需要手动调整

## 故障排除

### 问题 1：Tests run: 0

**原因**：缺少 `junit-jupiter-engine` 依赖

**解决**：
```bash
# 重新运行依赖迁移
bash ~/.claude/skills/junit5-migrator/migrate.sh --deps-only

# 验证依赖
grep -A3 "junit-jupiter-engine" pom.xml
```

### 问题 2：编译错误

**原因**：部分导入语句未正确替换

**解决**：
```bash
# 查找残留的 JUnit4 导入
find ./ -name "*.java" -type f | xargs grep "import org.junit.Test"

# 重新运行代码迁移
bash ~/.claude/skills/junit5-migrator/migrate.sh --code-only
```

### 问题 3：测试失败

**原因**：测试逻辑需要调整

**解决**：
1. 检查测试生命周期方法（`@BeforeEach` vs `@Before`）
2. 检查异常测试（JUnit5 使用 `assertThrows`）
3. 检查参数化测试（JUnit5 使用 `@ParameterizedTest`）

## 迁移检查清单

迁移完成后，请确认：

- [ ] `junit:junit` 依赖已移除
- [ ] `junit-jupiter-engine` 已添加（或通过 spring-boot-starter-test）
- [ ] `maven-surefire-plugin` >= 2.22.2
- [ ] 所有测试文件的 import 已更新为 `org.junit.jupiter.api.*`
- [ ] 所有注解已替换（`@Before` → `@BeforeEach` 等）
- [ ] 所有测试类和测试方法都是 `public` 的
- [ ] 编译通过：`mvn clean test-compile`
- [ ] 测试运行正常：`mvn test`（Tests run > 0）
- [ ] 所有测试通过
- [ ] 代码已提交到 Git

## 手动处理场景

以下场景可能需要手动调整（junit5-migrator 无法自动处理）：

### 1. 异常测试

**JUnit4:**
```java
@Test(expected = IllegalArgumentException.class)
public void testException() {
    // code that throws exception
}
```

**JUnit5:**
```java
@Test
public void testException() {
    assertThrows(IllegalArgumentException.class, () -> {
        // code that throws exception
    });
}
```

### 2. 参数化测试

**JUnit4:**
```java
@RunWith(Parameterized.class)
public class ParameterizedTest {
    @Parameters
    public static Collection<Object[]> data() { ... }
}
```

**JUnit5:**
```java
public class ParameterizedTest {
    @ParameterizedTest
    @ValueSource(strings = {"foo", "bar"})
    void testWithValueSource(String arg) { ... }
}
```

### 3. 自定义 Rules

**JUnit4:**
```java
@Rule
public TemporaryFolder folder = new TemporaryFolder();
```

**JUnit5:**
```java
@TempDir
Path tempDir;
```

## 相关工具

- **junit5-migrator**: 自动化迁移工具（本命令使用）
- **mvn-tester**: Maven 测试运行工具
- **openclover**: 代码覆盖率工具

## 参考资料

- [JUnit5 官方文档](https://junit.org/junit5/docs/current/user-guide/)
- [JUnit4 到 JUnit5 迁移指南](https://junit.org/junit5/docs/current/user-guide/#migrating-from-junit4)
- [Spring Boot 测试指南](https://docs.spring.io/spring-boot/docs/current/reference/html/features.html#features.testing)
