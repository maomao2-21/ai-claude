---
allowed-tools: Bash(find:*), Bash(mvn:*), Bash(grep:*), Bash(sed:*), Bash(cut:*), Bash(head:*), Bash(ls:*), Bash(cat:*), Bash(echo:*), Bash(awk:*), Bash(sort:*), Bash(uniq:*), Bash(mkdir:*), Bash(tree:*), Bash(cp:*), Agent(*), Read(*), Write(*), Edit(*), MultiEdit(*), Glob(*), Grep(*)
description: 快速设置Java项目配置，生成简洁的CLAUDE.md帮助快速上手开发
---

您的目标是为当前 Java 项目生成一份**简洁的 `CLAUDE.md`**，重点是**发现并记录项目的规则和约束（Rules/Laws）**，让 Claude Code 遵守研发团队的偏好。

## 核心原则

- **规则优先**：重点发现项目中隐含的编码规范、命名约定、架构约束
- **简明扼要**：不需要教 Claude 如何写代码，只需告诉它必须遵守什么
- **可执行性**：每条规则都应该是明确的、可检验的

## 项目基础信息

- git remote: !`git remote -v`
- 项目目录: !`pwd`

## 执行流程

### 1. 部署项目 Skills

```bash
SKILLS_SOURCE="$HOME/.claude/java-project-skills"
SKILLS_TARGET=".claude/skills"
if [ -d "$SKILLS_SOURCE" ]; then
    mkdir -p "$SKILLS_TARGET"
    cp -r "$SKILLS_SOURCE/"* "$SKILLS_TARGET/"
    echo "✅ Skills 已部署"
fi
```

### 2. 技术栈检测 (Subagent 1)

启动一个 Explore Subagent，快速检测项目技术栈：

**检测项**:
- Java 版本 (pom.xml 中的 `<java.version>` 或 `<maven.compiler.source>`)
- Spring Boot 版本
- MySQL 版本 (如果能从配置文件中发现)
- JUnit 版本 (检查是否使用 JUnit 5: `junit-jupiter` vs `junit 4.x`)
- 其他关键依赖 (MyBatis/JPA, Redis, Dubbo, Nacos, RocketMQ 等)

**输出**: 技术栈清单 + JUnit 5 就绪状态

### 3. 规则发现 (Subagent 2)

启动另一个 Explore Subagent，**深度挖掘项目中的规则和约束**：

**搜索位置**:
- 已有的 `CLAUDE.md`、`AGENTS.md`、`CONTRIBUTING.md`、`README.md`
- 代码注释中的 `// NOTE:`, `// IMPORTANT:`, `// TODO:`, `@Deprecated` 说明
- 异常类的设计（如 `BizException` vs `ServiceException`）
- 配置类中的约定（如 Nacos 配置的使用方式）

**重点发现**:
1. **命名规则**: DTO/VO/Input/Request 的命名约定
2. **分层约束**: Controller/Service/Mapper 的职责边界
3. **禁止事项**: 代码中明确禁止的做法（如直接使用 SQL Template）
4. **日志规范**: 使用 SLF4J 还是其他，日志级别的使用场景
5. **异常处理**: 业务异常 vs 系统异常的区分方式
6. **测试规范**: 测试数据的获取方式，Mock 的使用规范
7. **配置管理**: Nacos 配置的使用模式，环境变量的管理

**输出**: 发现的规则列表（每条规则一句话描述）

### 4. 生成 CLAUDE.md

检查是否已存在 `CLAUDE.md`。如存在则增量更新，如不存在则创建。

**CLAUDE.md 模板**:

````markdown
# {项目名称}

> 一句话描述

## 技术栈

| 组件 | 版本 | 备注 |
|------|------|------|
| Java | x.x | |
| Spring Boot | x.x.x | |
| MySQL | x.x | |
| JUnit | 4.x / 5.x | ⚠️ 未迁移到 JUnit 5 (如适用) |
| ... | ... | |

{如果 JUnit 未使用 5.x，添加以下警告}

> ⚠️ **JUnit 5 迁移提醒**: 本项目仍在使用 JUnit 4，建议使用 `/xm:junit5-migration` 进行迁移。

## 项目规则 (Rules)

### 🚫 禁止事项

- 禁止使用 `System.out.println`，必须使用 `@Slf4j` + `log.info/warn/error`
- 禁止在代码中直接写 SQL，必须通过 Mapper 层操作数据库
- {其他发现的禁止事项}

### ✅ 必须遵守

- Controller 只做参数校验和结果封装，业务逻辑放在 Service 层
- 所有对外接口必须有日志记录入参
- {其他发现的必须遵守事项}

### 📛 命名规范

| 类型 | 规范 | 示例 |
|------|------|------|
| 请求对象 | Xxx**Input** 或 Xxx**Request** | `PlaceOrderInput` |
| 响应对象 | Xxx**VO** | `OrderVO` |
| 数据传输 | Xxx**DTO** | `OrderItemDTO` |
| 数据库实体 | 业务名称 (无后缀) | `Orders`, `Merchant` |
| 服务接口 | Xxx**Service** | `OrderService` |
| 服务实现 | Xxx**ServiceImpl** | `OrderServiceImpl` |

### 🔧 异常处理

```java
// 业务异常 (用户可理解的错误)
throw new BizException("订单状态异常");

// 系统异常 (内部错误)
throw new DefaultServiceException("系统异常");
```

### 📝 日志规范

```java
@Slf4j
@Service
public class XxxService {
    public void doSomething(Long id) {
        log.info("开始处理, id={}", id);
        // ...
        log.info("处理完成, id={}, result={}", id, result);
    }
}
```

## 测试规范

### 运行测试

```bash
bash .claude/skills/mvn-tester/mvn-tester.sh [TestClassName]
bash .claude/skills/mvn-tester/mvn-tester.sh [TestClassName#testMethodName]
```

### 测试规则

- 使用 JUnit 5 注解 (`@Test`, `@DisplayName`, `@BeforeEach`)
- 测试数据通过 `mysql-executor` Skill 从测试环境获取，或使用项目现有的 Builder/Factory
- 禁止在测试代码中直接写 SQL Template，必须使用 Mapper

## 本地开发

### 启动应用

```bash
bash .claude/skills/restart/restart.sh
```

### 构建

```bash
mvn clean package -DskipTests
```
````

### 5. 验证

- 确认 `.claude/skills` 目录存在
- 确认 `CLAUDE.md` 包含技术栈信息和项目规则
- 如果 JUnit 4 未迁移，确认警告信息已添加

## 最终要求

生成的 `CLAUDE.md` 应该：
1. **3 分钟内读完** - 不需要冗长的教程
2. **规则明确** - 每条规则都是可执行的约束
3. **便于遵守** - Claude 读完就知道什么能做、什么不能做
