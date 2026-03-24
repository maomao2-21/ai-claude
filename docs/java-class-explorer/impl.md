# Java Class Explorer Skill 技术方案

## 功能描述

Java Class Explorer 是一个 Claude Code Skill，用于探索和查看 Java 类的完整源代码。当 Claude Code 需要深入理解某个第三方库的类（如 `com.alibaba.fastjson.JSON`）时，可以使用此 Skill 获取完整的 Java 源代码。

### 核心功能

1. **根据类全限定名查找 jar 包**：在 Maven 本地仓库 (`~/.m2/repository/`) 中定位包含该类的 jar 文件
2. **优先使用源码**：如果存在 `*-sources.jar`，直接从中提取 `.java` 源文件
3. **自动反编译**：如果没有源码 jar，则从普通 jar 中提取 `.class` 文件并使用 CFR 反编译
4. **输出完整源代码**：输出完整的 Java 源文件内容，供 Claude Code 理解类的字段、方法和实现

## 系统现状

### 现有基础设施

- **Skills 目录**：`/claude/skills/`，已有 14 个 skills
- **标准结构**：`SKILL.md` + `run.sh` + 实现脚本
- **Shell 脚本实现**：适合此类命令行工具型 skill

### 技术环境

| 组件 | 状态 | 说明 |
|------|------|------|
| Java | ✅ 可用 | OpenJDK 8.0.432 (Zulu) |
| jar 命令 | ✅ 可用 | JDK 内置 |
| unzip 命令 | ✅ 可用 | macOS 内置 |
| Maven 仓库 | ✅ 存在 | `~/.m2/repository/`，约 4,567 个 jar |
| Sources JAR | ✅ 部分存在 | 约 33% 的包有源码 jar |
| CFR 反编译器 | ❌ 需安装 | 需要下载 cfr.jar |

## 性能优化

### 优化策略

1. **项目依赖优先搜索**
   - 使用 `mvn dependency:build-classpath` 获取当前项目的依赖列表
   - 只搜索项目实际使用的 jar，而不是整个 `~/.m2/repository`
   - classpath 缓存 1 小时，避免重复执行 Maven 命令

2. **使用 zipinfo 替代 jar tf**
   - `zipinfo -1` 比 `jar tf` 快 10 倍
   - 原因：`jar tf` 需要启动 JVM，而 `zipinfo` 是原生命令

3. **去重优化**
   - 对 jar 列表去重，避免重复搜索
   - 对搜索结果去重，同一个类只显示一次

### 性能数据

在包含 1699 个依赖的大型项目中测试：

| 优化前 | 优化后 | 提升 |
|--------|--------|------|
| 77 秒 | 1.4 秒 | 55x |

## 实现的关键点

### 1. 灵活的输入方式

支持多种类名输入格式，降低使用门槛：

| 输入格式 | 示例 | 搜索模式 |
|---------|------|---------|
| 全限定名 | `com.alibaba.fastjson2.JSON` | 精确匹配 `com/alibaba/fastjson2/JSON.class` |
| 简单类名 | `JSON` | 模糊匹配 `*/JSON.class` |
| 部分路径 | `fastjson2.JSON` | 模糊匹配 `*/fastjson2/JSON.class` |
| 内部类 | `Lists$Partition` 或 `Lists.Partition` | 支持 `$` 和 `.` 作为内部类分隔符 |

**多结果处理**：当简单类名匹配多个类时，列出所有匹配项供用户选择：

```
[INFO] 找到 3 个匹配的类:
  1. com.alibaba.fastjson2.JSON (fastjson2-2.0.51.jar)
  2. com.alibaba.fastjson.JSON (fastjson-1.2.83.jar)
  3. com.google.gson.Json (gson-2.10.jar)

请输入序号选择 (1-3):
```

### 2. 类名到 JAR 路径的映射

Maven 仓库路径规则：
```
~/.m2/repository/{groupId路径}/{artifactId}/{version}/{artifactId}-{version}.jar
```

**搜索策略**：
1. 根据输入类型选择精确匹配或模糊匹配
2. 遍历仓库中的 jar 文件，使用 `jar tf` 检查内容
3. 缓存搜索结果以提升后续查询性能

### 2. 源码提取优先级

```
1. 检查 *-sources.jar 是否存在
   ├── 存在 → 使用 unzip 提取 .java 文件
   └── 不存在 → 进入步骤 2

2. 从普通 jar 提取 .class 文件
   ├── 使用 jar xf 或 unzip 提取
   └── 使用 CFR 反编译为 .java

3. 输出完整源代码
```

### 3. CFR 反编译器集成

CFR 是目前最好的 Java 反编译器，支持 Java 8-21 的所有特性。

**安装方式**：
```bash
mkdir -p ~/.claude/tools
curl -L https://www.benf.org/other/cfr/cfr-0.152.jar -o ~/.claude/tools/cfr.jar
```

**使用方式**：
```bash
java -jar ~/.claude/tools/cfr.jar /path/to/Class.class
```

### 4. 临时文件管理

- 使用 `/tmp/java-class-explorer/` 作为临时工作目录
- 每次执行前清理旧文件
- 提取和反编译操作在临时目录中进行

## 工作流程

```
用户输入: com.alibaba.fastjson2.JSON
           │
           ▼
    ┌──────────────────┐
    │ 1. 解析类全限定名  │
    │    转换为文件路径  │
    │ com/alibaba/...  │
    └────────┬─────────┘
             │
             ▼
    ┌──────────────────┐
    │ 2. 搜索 Maven 仓库│
    │  查找包含该类的jar│
    └────────┬─────────┘
             │
             ▼
    ┌──────────────────┐
    │ 3. 检查 sources  │
    │    jar 是否存在   │
    └────────┬─────────┘
             │
     ┌───────┴───────┐
     │               │
     ▼               ▼
 [有源码]        [无源码]
     │               │
     ▼               ▼
┌─────────┐   ┌─────────────┐
│提取.java│   │提取.class   │
│  文件   │   │CFR反编译    │
└────┬────┘   └──────┬──────┘
     │               │
     └───────┬───────┘
             │
             ▼
    ┌──────────────────┐
    │ 4. 输出完整源代码 │
    └──────────────────┘
```

## 技术方案

### 目录结构

```
claude/skills/java-class-explorer/
├── SKILL.md              # Skill 定义文档
├── run.sh                # 主入口脚本
├── lib/
│   └── cfr.jar           # CFR 反编译器 (首次运行时下载)
├── cache/
│   └── jar-index.txt     # jar 包索引缓存 (运行时生成)
└── README.md             # 详细使用文档
```

### 核心脚本逻辑 (run.sh)

```bash
#!/bin/bash

# 参数: 类的全限定名
CLASS_NAME="$1"

# 1. 检查 CFR 是否安装，未安装则自动下载
ensure_cfr_installed

# 2. 将类名转换为文件路径
CLASS_PATH="${CLASS_NAME//./\/}"  # com.example.Foo -> com/example/Foo

# 3. 在 Maven 仓库中搜索包含该类的 jar
find_jar_containing_class "$CLASS_PATH"

# 4. 检查是否有 sources jar
SOURCES_JAR="${JAR_FILE/-\([0-9]*\).jar/-\1-sources.jar}"

if [[ -f "$SOURCES_JAR" ]]; then
    # 5a. 从 sources jar 提取源代码
    extract_from_sources_jar "$SOURCES_JAR" "$CLASS_PATH.java"
else
    # 5b. 反编译 class 文件
    extract_and_decompile "$JAR_FILE" "$CLASS_PATH.class"
fi

# 6. 输出源代码
cat "$OUTPUT_FILE"
```

### 搜索优化策略

由于 Maven 仓库可能包含数千个 jar 文件，直接遍历搜索会很慢。采用以下优化：

1. **智能路径猜测**：根据类名的包路径，优先搜索匹配的目录
   - `com.alibaba.fastjson2.JSON` → 优先搜索 `com/alibaba/fastjson2/`

2. **索引缓存**：首次搜索时建立索引，后续使用缓存
   - 索引格式: `jar路径:类列表`

3. **增量更新**：只在 jar 文件修改时间变化时重建索引

## 开发任务列表

| ID | 任务 | 优先级 | 预计复杂度 |
|----|------|--------|-----------|
| 1 | 创建 SKILL.md 文件，定义 skill 元数据 | P0 | 低 |
| 2 | 实现 run.sh 主入口脚本框架 | P0 | 中 |
| 3 | 实现 CFR 自动下载和安装逻辑 | P0 | 低 |
| 4 | 实现灵活的类名解析（支持简单名/部分路径/全限定名） | P0 | 中 |
| 5 | 实现 Maven 仓库搜索逻辑（支持精确和模糊匹配） | P0 | 高 |
| 6 | 实现多结果交互选择 | P0 | 中 |
| 7 | 实现 sources jar 提取逻辑 | P0 | 中 |
| 8 | 实现 class 文件提取和反编译逻辑 | P0 | 中 |
| 9 | 实现索引缓存机制 | P1 | 中 |
| 10 | 添加错误处理和用户友好提示 | P1 | 低 |
| 11 | 编写 README.md 文档 | P2 | 低 |

## 测试用例列表

### 集成测试

| ID | 测试场景 | 输入 | 期望输出 |
|----|---------|------|---------|
| T1 | 全限定名 + 有源码 | `com.google.common.collect.Lists` | Guava Lists.java 完整源代码 |
| T2 | 全限定名 + 无源码 | `com.alibaba.fastjson2.JSON` | 反编译后的 JSON.java 源代码 |
| T3 | 简单类名（唯一匹配） | `ImmutableList` | 直接输出源代码 |
| T4 | 简单类名（多个匹配） | `JSON` | 列出多个匹配项供选择 |
| T5 | 部分路径 | `collect.Lists` | 匹配 Guava 的 Lists 类 |
| T6 | 内部类（$分隔） | `Lists$Partition` | 内部类源代码 |
| T7 | 内部类（.分隔） | `Lists.Partition` | 内部类源代码 |
| T8 | 不存在的类 | `NonExistentClass` | 错误提示：找不到该类 |

### 验证标准

1. **源码完整性**：输出应包含完整的 package 声明、import 语句、类定义、所有字段和方法
2. **可读性**：反编译代码应接近原始源码质量，包含正确的泛型、lambda 表达式等
3. **性能**：首次搜索可能需要几秒，后续使用缓存应在 1 秒内完成
4. **错误处理**：所有错误情况应给出清晰的错误信息

## 使用示例

```bash
# 简单类名 - 如果有多个匹配会提示选择
/java-class-explorer JSON
/java-class-explorer Lists

# 部分路径 - 缩小搜索范围
/java-class-explorer fastjson2.JSON
/java-class-explorer collect.Lists

# 全限定名 - 精确匹配
/java-class-explorer com.google.common.collect.Lists
/java-class-explorer com.alibaba.fastjson2.JSON

# 内部类 - 两种写法都支持
/java-class-explorer Lists$Partition
/java-class-explorer Lists.Partition
```

## 注意事项

1. **首次运行**：需要下载 CFR 反编译器（约 2MB），需要网络连接
2. **索引构建**：首次搜索某个类时可能需要几秒钟构建索引
3. **反编译质量**：反编译代码可能与原始源码有细微差异（如变量名）
4. **内存使用**：大型 jar 文件的反编译可能需要较多内存
