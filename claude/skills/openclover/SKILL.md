---
name: openclover
description: 使用 OpenClover 运行代码覆盖率测试并生成报告（仅支持纯单元测试，不支持 @SpringBootTest 集成测试）
allowed-tools: [Read, Write, Bash]
---

# OpenClover 代码覆盖率工具

## ⚠️ 重要限制

**此 Skill 仅支持纯单元测试，不支持集成测试！**

- ✅ **推荐使用**: `@ExtendWith(MockitoExtension.class)` 的纯单元测试
- ❌ **不支持**: `@SpringBootTest` 集成测试
- **原因**: OpenClover 的字节码插桩会导致 Spring 容器加载失败、Dubbo 服务注册失败等问题
- **检测机制**: 脚本会自动检测测试类是否使用 `@SpringBootTest`，如果是则拒绝运行

### 为什么不支持集成测试？

OpenClover 通过字节码插桩来收集覆盖率数据，这会导致：
1. Spring Boot 容器初始化失败
2. Dubbo 服务注册/订阅失败
3. 依赖注入异常（Bean 创建失败）
4. 需要完整外部依赖（MySQL、Redis、Nacos 等）

### 测试类对比示例

❌ **不支持的集成测试**（会被自动拒绝）:
```java
@SpringBootTest(classes = Application.class)
@ActiveProfiles("dev")
public class MyServiceTest {
    @Autowired
    private MyService myService;
    // 此类会被 openclover 拒绝运行
}
```

✅ **推荐的纯单元测试**（完美支持）:
```java
@ExtendWith(MockitoExtension.class)
public class MyServiceUnitMockTest {
    @Mock
    private DependencyService dependencyService;

    @InjectMocks
    private MyService myService;

    @Test
    void testMethod() {
        // 纯单元测试，无需 Spring 容器
    }
}
```

### 如何创建纯单元测试

1. **测试类放在被测代码的同一模块**（如 `application` 模块）
2. **使用 Mockito 注解**：
   - `@ExtendWith(MockitoExtension.class)` - JUnit 5 扩展
   - `@Mock` - Mock 依赖
   - `@InjectMocks` - 注入被测对象
3. **测试命名建议**：使用 `*UnitMockTest` 或 `*UnitTest` 后缀区分集成测试

## 功能描述

此 Skill 的核心能力是**运行 OpenClover 代码覆盖率测试**（仅针对纯单元测试）：

- **自动检测测试类型**：拒绝运行 `@SpringBootTest` 集成测试
- 自动检查/配置 POM 中的 OpenClover 插件（智能检测 POM 结构）
- 运行覆盖率测试（只执行纯单元测试，安静模式减少日志）
- **智能检测多模块项目，自动生成聚合报告**（解决测试代码覆盖率统计问题）
- **测试完成后自动展示覆盖率结果**（带颜色的可视化表格 + JSON 数据）
- 输出紧凑的 JSON 格式覆盖率摘要（供 AI 解析）
- 支持单模块项目强制聚合

## 使用方式

### 命令格式

**1. 运行覆盖率测试**（自动配置 + 自动展示结果）：

```bash
bash ~/.claude/skills/openclover/run.sh run <UnitMockTestClassName>
# 注意：测试类必须是纯单元测试，不能使用 @SpringBootTest
# 输出: Maven 测试日志（安静模式）+ 彩色覆盖率摘要表格 + JSON 数据
```

**2. 手动检查/配置 OpenClover**（可选，run 会自动调用）：

```bash
bash ~/.claude/skills/openclover/run.sh setup
```

**3. 使用指定 Spring Profile**（可选，但对纯单元测试无意义）：

```bash
bash ~/.claude/skills/openclover/run.sh run -p qa <UnitMockTestClassName>
```

**4. 多模块项目自动聚合报告**（无需 -a 参数）：

```bash
bash ~/.claude/skills/openclover/run.sh run <UnitMockTestClassName>
# 多模块项目会自动检测并启用聚合模式
```

**5. 单模块项目强制聚合报告**：

```bash
bash ~/.claude/skills/openclover/run.sh run -a <UnitMockTestClassName>
```

**6. 查看覆盖率摘要（JSON格式）**：

```bash
bash ~/.claude/skills/openclover/run.sh summary
# 自动识别聚合报告或单模块报告
```

**7. 查看特定类的覆盖率**：

```bash
bash ~/.claude/skills/openclover/run.sh summary -t UserService
```

**8. 打开 HTML 报告**：

```bash
bash ~/.claude/skills/openclover/run.sh open
# 自动打开聚合报告（多模块）或单模块报告
```

### 参数说明

| 参数 | 说明 |
|------|------|
| `-p, --profile <env>` | Spring 配置环境（默认: dev，对纯单元测试无效） |
| `-a, --aggregate` | 强制生成聚合报告（多模块项目自动启用，单模块项目可选） |
| `-t, --target <class>` | 过滤特定类的覆盖率（用于 summary 命令） |

### 输出说明

**run 命令自动展示覆盖率结果**（测试完成后）：

1. **人类可读的彩色表格**：
```
┌─────────────────────────────────────────────┐
│  覆盖率摘要                                 │
├─────────────────────────────────────────────┤
│  行覆盖率:    85.5% ✓ (目标: 80%)     │
│  分支覆盖率:  72.3% ✓ (目标: 70%)     │
│  方法覆盖率:  91.2% ✓ (目标: 90%)     │
├─────────────────────────────────────────────┤
│  详细数据                                   │
│    语句: 855/1000                           │
│    分支: 145/200                            │
│    方法: 46/50                              │
└─────────────────────────────────────────────┘
```

2. **紧凑的 JSON 数据**（供 AI 解析）：

```json
{
  "project": {
    "line_coverage": 85.5,
    "branch_coverage": 72.3,
    "method_coverage": 91.2,
    "statements": { "total": 1000, "covered": 855 },
    "conditionals": { "total": 200, "covered": 145 },
    "methods": { "total": 50, "covered": 46 }
  },
  "targets": {
    "line": 80,
    "branch": 70,
    "method": 90
  },
  "status": {
    "line_ok": true,
    "branch_ok": true,
    "method_ok": true
  }
}
```

## 使用示例

### 示例 1：完整覆盖率测试流程（多模块项目）

```
1. 运行覆盖率测试（自动检测并配置聚合模式）：
   bash ~/.claude/skills/openclover/run.sh run UserServiceMockTest
   # 输出: "检测到多模块项目，自动启用聚合报告模式"

2. 查看覆盖率摘要（自动使用聚合报告）：
   bash ~/.claude/skills/openclover/run.sh summary

3. 如果未达标，补充测试用例后重新运行
```

### 示例 2：查看特定类覆盖率

```
bash ~/.claude/skills/openclover/run.sh summary -t UserService
```

### 示例 3：单模块项目强制聚合

```
# 单模块项目默认不聚合，但可以通过 -a 参数强制聚合
bash ~/.claude/skills/openclover/run.sh run -a UserServiceMockTest
```

## 覆盖率目标

| 指标 | 目标值 |
|------|--------|
| 行覆盖率 | >= 80% |
| 分支覆盖率 | >= 70% |
| 方法覆盖率 | >= 90% |

## 注意事项

1. **仅支持纯单元测试**：
   - ✅ 使用 `@ExtendWith(MockitoExtension.class)` 的测试类
   - ❌ 使用 `@SpringBootTest` 的测试类（会被自动拒绝）
   - 脚本会自动检测测试类文件，如发现 `@SpringBootTest` 注解将停止运行并提示错误

2. **测试类命名建议**：
   - 推荐使用 `*UnitMockTest` 或 `*UnitTest` 后缀
   - 避免使用 `*Test` 或 `*IntegrationTest`（容易与集成测试混淆）

3. **测试类位置**：
   - 将纯单元测试放在被测代码的同一模块（如 `application` 模块）
   - 不要放在 `starter` 模块中（starter 通常用于集成测试）

4. **自动配置 + 智能 POM 编辑**：
   - run 命令会自动检测并配置 OpenClover，无需手动调用 setup
   - 脚本会智能检测 POM 结构并自动添加配置：
     - 多模块项目：优先添加到 `<pluginManagement>`，兜底到 `<build><plugins>`
     - 单模块项目：添加到 `<build><plugins>`，如无则自动创建 build 结构

5. **安静模式减少日志**：使用 `-B -q` 参数，只显示关键信息

6. **自动展示结果**：测试完成后立即展示彩色表格 + JSON 数据

7. **Dubbo 优化已内置**（对纯单元测试无效）：脚本自动禁用 Dubbo 注册/订阅

8. **智能聚合模式**：
   - 多模块项目（pom.xml > 1）自动启用聚合报告
   - 单模块项目默认不聚合，可通过 `-a` 参数强制启用
   - 聚合报告会统计所有模块的覆盖率，避免只统计测试代码本身

9. **覆盖率统计对象**：
   - 聚合模式：统计被测代码（如 application 模块）的覆盖率
   - 非聚合模式：统计当前模块的覆盖率

10. **集成测试检测**：
    - 脚本会在运行前检测测试类源文件
    - 如果发现 `@SpringBootTest` 注解，会立即停止并显示错误信息
    - 错误信息会提示用户创建纯单元测试类
