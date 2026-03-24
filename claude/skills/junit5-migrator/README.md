# JUnit5 迁移工具 (junit5-migrator)

自动化 JUnit4 到 JUnit5 迁移工具，一键完成依赖更新、代码替换、测试验证全流程。

## 快速开始

```bash
# 完整迁移流程
bash ~/.claude/skills/junit5-migrator/migrate.sh

# 仅迁移依赖
bash ~/.claude/skills/junit5-migrator/migrate.sh --deps-only

# 仅迁移代码
bash ~/.claude/skills/junit5-migrator/migrate.sh --code-only

# 迁移并验证测试
bash ~/.claude/skills/junit5-migrator/migrate.sh --verify --test-class UserServiceTest
```

## 核心功能

### 1. 依赖迁移

- ✅ 自动备份 pom.xml
- ✅ 移除 JUnit4 依赖 (junit:junit)
- ✅ 移除 junit-vintage-engine
- ✅ **智能检测 Spring Boot 项目**
  - Spring Boot: 添加 `spring-boot-starter-test` (排除 vintage)
  - 非 Spring Boot: 添加 `junit-jupiter-api` + `junit-jupiter-engine`
- ✅ **确保 junit-jupiter-engine 存在**（解决 Tests run: 0 问题）
- ✅ 更新 maven-surefire-plugin 到 2.22.2

### 2. 代码迁移

自动替换：

**Import 语句**
- `org.junit.Test` → `org.junit.jupiter.api.Test`
- `org.junit.Before` → `org.junit.jupiter.api.BeforeEach`
- `org.junit.After` → `org.junit.jupiter.api.AfterEach`
- `org.junit.BeforeClass` → `org.junit.jupiter.api.BeforeAll`
- `org.junit.AfterClass` → `org.junit.jupiter.api.AfterAll`
- `org.junit.Ignore` → `org.junit.jupiter.api.Disabled`
- `org.junit.Assert` → `org.junit.jupiter.api.Assertions`

**注解**
- `@Before` → `@BeforeEach`
- `@After` → `@AfterEach`
- `@BeforeClass` → `@BeforeAll`
- `@AfterClass` → `@AfterAll`
- `@Ignore` → `@Disabled`
- `@RunWith(SpringRunner.class)` → `@ExtendWith(SpringExtension.class)`

**断言方法**
- `Assert.*` → `Assertions.*`

### 3. 测试验证

使用 mvn-tester 自动运行测试验证迁移结果。

## 参数说明

| 参数 | 说明 |
|------|------|
| `--deps-only` | 仅更新 Maven 依赖，不修改代码 |
| `--code-only` | 仅迁移测试代码，不修改依赖 |
| `--verify` | 迁移后运行测试验证 |
| `--test-class <class>` | 指定测试类（配合 --verify 使用） |
| `--dry-run` | 预览模式，不实际修改文件 |
| `-h, --help` | 显示帮助信息 |

## 使用场景

### 场景 1：完整迁移

```bash
# 一次性完成依赖和代码迁移
bash ~/.claude/skills/junit5-migrator/migrate.sh

# 验证结果
git diff
bash ~/.claude/skills/mvn-tester/mvn-tester.sh UserServiceTest
```

### 场景 2：分步迁移

```bash
# 步骤 1：先迁移依赖
bash ~/.claude/skills/junit5-migrator/migrate.sh --deps-only

# 步骤 2：手动检查 pom.xml
cat pom.xml

# 步骤 3：再迁移代码
bash ~/.claude/skills/junit5-migrator/migrate.sh --code-only
```

### 场景 3：预览模式

```bash
# 查看将要进行的修改（不实际修改）
bash ~/.claude/skills/junit5-migrator/migrate.sh --dry-run
```

### 场景 4：迁移并验证

```bash
# 迁移后立即运行测试验证
bash ~/.claude/skills/junit5-migrator/migrate.sh --verify --test-class OrderServiceTest
```

## 重要提示

### 关键依赖

**junit-jupiter-engine 是必须的！**

- 没有此依赖会导致 "Tests run: 0" 问题
- Surefire 2.22.2 需要此依赖才能发现并执行 JUnit5 测试
- 脚本会自动确保此依赖存在

### Spring Boot 特殊处理

- 自动检测是否为 Spring Boot 项目
- Spring Boot 项目使用 `spring-boot-starter-test`（已包含 junit-jupiter-engine）
- 自动排除 `junit-vintage-engine`

### 备份机制

- 自动备份 pom.xml → pom.xml.backup
- 出现问题可手动恢复：
  ```bash
  mv pom.xml.backup pom.xml
  ```

## 故障排除

### 问题 1：Tests run: 0

**原因**：缺少 `junit-jupiter-engine` 依赖

**解决**：
```bash
# 重新运行依赖迁移
bash ~/.claude/skills/junit5-migrator/migrate.sh --deps-only

# 验证 pom.xml 中是否包含 junit-jupiter-engine
grep -A3 "junit-jupiter-engine" pom.xml
```

### 问题 2：@RunWith 未正确替换

**原因**：参数化测试或自定义 Runner

**解决**：需要手动处理，参考 JUnit5 文档

### 问题 3：部分测试失败

**原因**：测试逻辑需要调整

**解决**：
- 检查断言参数顺序
- 检查测试生命周期方法
- 查看测试失败详情

## 迁移检查清单

迁移完成后，请确认：

- [ ] `junit:junit` 已移除
- [ ] `junit-jupiter-engine` 已添加
- [ ] `maven-surefire-plugin` >= 2.22.2
- [ ] 所有测试文件的 import 已更新
- [ ] 所有注解已替换
- [ ] 测试运行正常（Tests run > 0）
- [ ] 所有测试通过
- [ ] 代码已提交到 Git

## 注意事项

1. **迁移前确保项目在 Git 版本控制下**
2. 迁移后运行完整测试套件验证
3. 逐个模块迁移（多模块项目）
4. 检查 CI/CD 流水线配置
5. 更新项目文档说明

## 相关工具

- [mvn-tester](../mvn-tester): Maven 测试运行工具
- [openclover](../openclover): 代码覆盖率工具
