# Java Class Explorer

探索 Java 类的完整源代码，帮助开发者和 AI 助手深入理解第三方库的实现细节。

## 概述

当你需要了解某个第三方库的类是如何实现的，但又不想手动去 Maven 仓库下载源码时，这个工具可以帮你：

1. 自动在本地 Maven 仓库中查找包含该类的 jar 包
2. 优先从 sources jar 中提取原始 Java 源代码
3. 如果没有源码包，自动反编译 .class 文件

## 安装

此 Skill 会随 `setup_claude_code.sh` 脚本自动安装到用户的 Claude Code 环境中。

### 依赖

- **Java 8+**：用于执行 jar 命令和 CFR 反编译器
- **CFR 反编译器**：首次运行时自动下载

## 使用方法

### 基本用法

```bash
/java-class-explorer <类名>
```

### 支持的输入格式

#### 1. 简单类名

只提供类名，工具会搜索所有匹配的类：

```bash
/java-class-explorer JSON
```

如果找到多个匹配，会提示选择：

```
找到 3 个匹配的类:

   1. com.alibaba.fastjson2.JSON              (fastjson2-2.0.51.jar)
   2. com.alibaba.fastjson.JSON               (fastjson-1.2.83.jar)
   3. com.google.gson.Json                    (gson-2.10.jar)

请输入序号选择 (1-3):
```

#### 2. 部分路径

提供包的部分路径以缩小搜索范围：

```bash
/java-class-explorer fastjson2.JSON
/java-class-explorer collect.Lists
```

#### 3. 全限定名

提供完整的类名进行精确匹配：

```bash
/java-class-explorer com.google.common.collect.Lists
/java-class-explorer org.springframework.beans.factory.BeanFactory
```

#### 4. 内部类

支持两种内部类分隔符：

```bash
/java-class-explorer Lists$Partition    # 使用 $ 分隔
/java-class-explorer Lists.Partition    # 使用 . 分隔（会自动转换）
```

## 性能优化

### 搜索策略

1. **项目依赖优先**：在 Maven 项目目录下运行时，优先搜索当前项目的依赖（通过 `mvn dependency:build-classpath`）
2. **全局搜索兜底**：如果项目依赖中未找到，再搜索整个 `~/.m2/repository`

### 技术优化

- 使用 `zipinfo` 替代 `jar tf`，速度提升 10 倍
- 依赖列表去重，避免重复搜索
- classpath 缓存（1小时有效），避免重复执行 Maven 命令

### 性能数据

在包含 1699 个依赖的大型项目中测试：

| 场景 | 耗时 |
|------|------|
| 全限定名搜索 | ~1.4 秒 |
| 简单类名搜索 | ~1.6 秒 |
| 反编译 | ~0.5 秒 |

## 工作原理

```
输入类名
    │
    ▼
┌─────────────────────┐
│ 1. 解析输入类型      │
│    (简单/部分/全限定) │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ 2. 搜索 Maven 仓库   │
│    ~/.m2/repository │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ 3. 多结果时提示选择  │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│ 4. 检查 sources jar │
└──────────┬──────────┘
           │
    ┌──────┴──────┐
    │             │
    ▼             ▼
[有源码]      [无源码]
    │             │
    ▼             ▼
提取 .java    反编译 .class
    │             │
    └──────┬──────┘
           │
           ▼
┌─────────────────────┐
│ 5. 输出完整源代码    │
└─────────────────────┘
```

## 输出示例

```java
// ==========================================
// Source: guava-30.1-jre.jar
// Class: com.google.common.collect.Lists
// ==========================================

package com.google.common.collect;

import ...

public final class Lists {
    private Lists() {}

    public static <E> ArrayList<E> newArrayList() {
        return new ArrayList<>();
    }

    // ... 完整的类实现
}
```

## 常见问题

### Q: 找不到类怎么办？

可能的原因：
1. 该类所属的依赖未下载到本地 Maven 仓库
2. 类名拼写错误

解决方法：
- 检查类名是否正确
- 在项目中添加该依赖并运行 `mvn dependency:resolve`

### Q: 反编译的代码和原始代码有差异？

这是正常的。反编译器无法恢复：
- 原始变量名（会使用 var1, var2 等）
- 代码注释
- 某些语法糖的原始形式

如果需要原始源码，建议：
1. 下载对应的 sources jar
2. 或在 IDE 中配置自动下载源码

### Q: 首次运行很慢？

首次运行需要：
1. 下载 CFR 反编译器（约 2MB）
2. 扫描 Maven 仓库建立索引

后续运行会使用缓存，速度会快很多。

## 技术细节

- **反编译器**：CFR (Class File Reader) - 支持 Java 8-21 的所有特性
- **缓存位置**：`~/.claude/skills/java-class-explorer/cache/`
- **临时文件**：`/tmp/java-class-explorer/`
