---
name: java-class-explorer
description: 探索 Java 类的完整源代码，输出所有匹配的类到 Markdown 文件
allowed-tools: [Bash, Read]
---

# Java Class Explorer

探索 Java 类的完整源代码，帮助 Claude Code 深入理解第三方库的类定义。

## 功能描述

- 从 Maven 本地仓库查找 jar 包，优先搜索当前项目依赖（1-2秒）
- 优先使用 sources jar 提取原始源代码
- 无源码时自动使用 CFR 反编译
- **输出所有匹配的类**到 `./docs/java-sources-{类名}.md`

## 使用方式

### 命令格式

**重要**：必须通过完整路径调用脚本，不要 cd 到 skill 目录：

```bash
bash ~/.claude/skills/java-class-explorer/run.sh <类名>
```

### 参数说明

| 参数 | 必填 | 说明 |
|------|------|------|
| `类名` | 是 | 要查找的 Java 类名 |

### 支持的输入格式

| 格式 | 示例 | 说明 |
|------|------|------|
| 简单类名 | `JSON`, `Lists` | 搜索所有匹配的类 |
| 部分路径 | `fastjson2.JSON` | 模糊匹配包含该路径的类 |
| 全限定名 | `com.alibaba.fastjson2.JSON` | 精确匹配 |

## 使用示例

### 示例 1：查找 JSON 类

```bash
bash ~/.claude/skills/java-class-explorer/run.sh JSON
```

### 示例 2：查找 Guava Lists 类

```bash
bash ~/.claude/skills/java-class-explorer/run.sh com.google.common.collect.Lists
```

### 示例 3：使用部分路径缩小范围

```bash
bash ~/.claude/skills/java-class-explorer/run.sh fastjson2.JSON
```

## 输出说明

### 输出文件

查询结果保存到当前工作目录：
```
./docs/java-sources-{类名}.md
```

### 输出策略

- **行数 ≤ 200**：直接输出内容到终端
- **行数 > 200**：输出文件路径，使用 Read 工具查看完整内容

### 输出格式

Markdown 格式，包含：
- 匹配的类数量
- 每个类的全限定名和来源 jar
- 完整的 Java 源代码

## 环境要求

- Java 8+ 环境
- Maven 本地仓库 (`~/.m2/repository`)
- CFR 反编译器（首次运行自动下载）

## 注意事项

1. **务必通过脚本运行**：使用 `bash ~/.claude/skills/java-class-explorer/run.sh` 调用，不要 cd 到 skill 目录
2. **首次运行**：需要下载 CFR 反编译器（约 2MB），需要网络连接
3. **项目依赖优先**：在 Maven 项目目录下运行时，优先搜索当前项目的依赖
4. **缓存机制**：classpath 缓存 1 小时，避免重复执行 Maven 命令
5. **反编译质量**：反编译代码可能与原始源码有细微差异（如变量名、注释丢失）
