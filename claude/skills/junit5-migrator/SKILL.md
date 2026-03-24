---
name: junit5-migrator
description: 自动化JUnit4到JUnit5迁移工具，包括依赖更新、代码注解替换、测试验证等完整流程
allowed-tools: [Read, Write, Bash, Edit]
---

# JUnit5 迁移工具 (junit5-migrator)

## 功能描述

此 Skill 的核心能力是**自动化 JUnit4 到 JUnit5 迁移**：

- 自动备份 pom.xml
- 移除 JUnit4 依赖
- 智能添加 JUnit5 依赖（Spring Boot 项目自动识别）
- **关键：确保 junit-jupiter-engine 存在**（解决 Tests run: 0 问题）
- 更新 maven-surefire-plugin 版本
- 批量替换测试代码中的注解和导入语句
- 自动处理 @RunWith 注解迁移
- 迁移完成后运行测试验证

## 使用方式

### 命令格式

**1. 完整迁移流程**（推荐）：

```bash
bash ~/.claude/skills/junit5-migrator/migrate.sh
```

**2. 仅依赖迁移**：

```bash
bash ~/.claude/skills/junit5-migrator/migrate.sh --deps-only
```

**3. 仅代码迁移**：

```bash
bash ~/.claude/skills/junit5-migrator/migrate.sh --code-only
```

**4. 迁移后验证测试**：

```bash
bash ~/.claude/skills/junit5-migrator/migrate.sh --verify
```

**5. 指定测试类验证**：

```bash
bash ~/.claude/skills/junit5-migrator/migrate.sh --verify --test-class UserServiceTest
```

### 参数说明

| 参数 | 说明 |
|------|------|
| `--deps-only` | 仅更新 Maven 依赖，不修改代码 |
| `--code-only` | 仅迁移测试代码，不修改依赖 |
| `--verify` | 迁移后运行测试验证 |
| `--test-class <class>` | 指定测试类（配合 --verify 使用） |
| `--dry-run` | 预览模式，不实际修改文件 |
| `-h, --help` | 显示帮助信息 |

## 迁移流程

### 步骤 1：依赖迁移

1. **备份 pom.xml**
2. **移除 JUnit4 依赖**：
   - `junit:junit`
   - `junit-vintage-engine`
3. **检测项目类型**：
   - Spring Boot 项目：使用 `spring-boot-starter-test`
   - 非 Spring Boot 项目：手动添加 JUnit5 依赖
4. **添加 JUnit5 依赖**：
   - Spring Boot：`spring-boot-starter-test`（排除 vintage）
   - 非 Spring Boot：`junit-jupiter-api` + `junit-jupiter-engine`
5. **更新 Surefire 插件**：升级到 2.22.2 或更高

### 步骤 2：代码迁移

自动替换以下内容：

**Import 语句：**
- `org.junit.Test` → `org.junit.jupiter.api.Test`
- `org.junit.Before` → `org.junit.jupiter.api.BeforeEach`
- `org.junit.After` → `org.junit.jupiter.api.AfterEach`
- `org.junit.BeforeClass` → `org.junit.jupiter.api.BeforeAll`
- `org.junit.AfterClass` → `org.junit.jupiter.api.AfterAll`
- `org.junit.Ignore` → `org.junit.jupiter.api.Disabled`
- `org.junit.Assert` → `org.junit.jupiter.api.Assertions`

**注解：**
- `@Before` → `@BeforeEach`
- `@After` → `@AfterEach`
- `@BeforeClass` → `@BeforeAll`
- `@AfterClass` → `@AfterAll`
- `@Ignore` → `@Disabled`
- `@RunWith(SpringRunner.class)` → `@ExtendWith(SpringExtension.class)`

**断言方法：**
- `Assert.assertEquals` → `Assertions.assertEquals`
- `Assert.assertTrue` → `Assertions.assertTrue`
- 其他 Assert 方法类似替换

### 步骤 3：验证测试

迁移完成后自动运行测试验证：

```bash
# 使用 mvn-tester 运行测试
bash ~/.claude/skills/mvn-tester/mvn-tester.sh <TestClass>
```

## 使用示例

### 示例 1：完整迁移流程

```bash
# 1. 执行完整迁移
bash ~/.claude/skills/junit5-migrator/migrate.sh

# 2. 查看迁移报告
# 输出：
#   ✅ 依赖迁移完成
#   ✅ 代码迁移完成（迁移了 15 个文件）
#   ✅ 备份文件：pom.xml.backup
```

### 示例 2：分步迁移

```bash
# 1. 先迁移依赖
bash ~/.claude/skills/junit5-migrator/migrate.sh --deps-only

# 2. 手动检查 pom.xml

# 3. 再迁移代码
bash ~/.claude/skills/junit5-migrator/migrate.sh --code-only
```

### 示例 3：迁移后验证

```bash
# 迁移并验证特定测试类
bash ~/.claude/skills/junit5-migrator/migrate.sh --verify --test-class OrderServiceTest
```

### 示例 4：预览模式

```bash
# 查看将要进行的修改（不实际修改）
bash ~/.claude/skills/junit5-migrator/migrate.sh --dry-run
```

## 重要提示

1. **关键依赖**：
   - 脚本确保 `junit-jupiter-engine` 一定存在
   - 没有此依赖会导致 "Tests run: 0" 问题
   - Surefire 2.22.2 需要此依赖才能发现并执行 JUnit5 测试

2. **Spring Boot 特殊处理**：
   - 自动检测是否为 Spring Boot 项目
   - 使用 `spring-boot-starter-test` 替代单独依赖
   - 自动排除 `junit-vintage-engine`

3. **@RunWith 迁移**：
   - `SpringRunner` → `SpringExtension`
   - `MockitoJUnitRunner` → `MockitoExtension`
   - 参数化测试需要手动处理

4. **备份机制**：
   - 自动备份 pom.xml → pom.xml.backup
   - 出现问题可手动恢复：`mv pom.xml.backup pom.xml`

5. **验证测试**：
   - 迁移后必须运行测试验证
   - 使用 `--verify` 自动运行测试
   - 确保所有测试通过后再提交代码

## 故障排除

### 问题 1：Tests run: 0

**原因**：缺少 `junit-jupiter-engine` 依赖

**解决**：
```bash
# 重新运行依赖迁移
bash ~/.claude/skills/junit5-migrator/migrate.sh --deps-only

# 手动检查 pom.xml 中是否包含：
# <dependency>
#   <groupId>org.junit.jupiter</groupId>
#   <artifactId>junit-jupiter-engine</artifactId>
# </dependency>
```

### 问题 2：@RunWith 未正确替换

**原因**：参数化测试或自定义 Runner

**解决**：需要手动处理，参考 JUnit5 文档

### 问题 3：部分测试失败

**原因**：断言参数顺序不同

**解决**：
- JUnit4: `assertEquals(expected, actual)`
- JUnit5: `assertEquals(expected, actual)` (相同，但错误消息更清晰)
- 检查测试逻辑是否正确

## 注意事项

1. 迁移前确保项目在 Git 版本控制下
2. 迁移后运行完整测试套件验证
3. 逐个模块迁移（多模块项目）
4. 检查 CI/CD 流水线配置
5. 更新项目文档说明
