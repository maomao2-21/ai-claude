# Java Class Explorer 开发任务文档

## 任务总览

| 分组 | 任务ID | 任务名称 | 依赖 | 文件 |
|------|--------|---------|------|------|
| A | 1 | 创建 SKILL.md | 无 | `SKILL.md` |
| A | 2 | 创建 README.md | 无 | `README.md` |
| B | 3 | 实现主入口脚本框架 | 无 | `run.sh` |
| B | 4 | 实现 CFR 下载安装 | 3 | `run.sh` |
| B | 5 | 实现灵活类名解析 | 3 | `run.sh` |
| B | 6 | 实现 Maven 仓库搜索（精确+模糊） | 3, 5 | `run.sh` |
| B | 7 | 实现多结果交互选择 | 3, 6 | `run.sh` |
| B | 8 | 实现源码提取 | 3, 6 | `run.sh` |
| B | 9 | 实现反编译逻辑 | 3, 4, 6 | `run.sh` |
| B | 10 | 实现索引缓存 | 3, 6 | `run.sh` |
| B | 11 | 添加错误处理和整合主流程 | 3-10 | `run.sh` |

## 任务分组说明

### 分组 A：文档任务（可并行）
- 不涉及代码逻辑，仅创建文档文件
- 与分组 B 完全正交，可以并行执行

### 分组 B：核心脚本任务（串行）
- 所有任务都修改 `run.sh` 文件
- 必须按依赖顺序串行执行

## 详细任务描述

---

### 任务 1：创建 SKILL.md

**文件**: `claude/skills/java-class-explorer/SKILL.md`

**内容要求**:

```yaml
---
name: java-class-explorer
description: 探索 Java 类的完整源代码，支持简单类名、部分路径或全限定名查找
allowed-tools: [Bash]
---
```

**功能描述部分**:
- 说明此 Skill 用于查看 Java 类的完整源代码
- 支持多种输入格式：简单类名、部分路径、全限定名
- 支持从 `~/.m2/repository` 查找 jar 包
- 优先使用 sources jar，无源码时自动反编译

**使用方式部分**:
```
/java-class-explorer <类名>
```

**参数说明**:
| 输入格式 | 示例 | 说明 |
|---------|------|------|
| 简单类名 | `JSON` | 搜索所有匹配的类，多个结果时提示选择 |
| 部分路径 | `fastjson2.JSON` | 模糊匹配包含该路径的类 |
| 全限定名 | `com.alibaba.fastjson2.JSON` | 精确匹配 |
| 内部类 | `Lists$Partition` 或 `Lists.Partition` | 支持两种分隔符 |

**示例**:
```bash
/java-class-explorer JSON
/java-class-explorer fastjson2.JSON
/java-class-explorer com.google.common.collect.Lists
/java-class-explorer Lists$Partition
```

---

### 任务 2：创建 README.md

**文件**: `claude/skills/java-class-explorer/README.md`

**内容要求**:
1. 概述：功能介绍
2. 支持的输入格式：简单类名、部分路径、全限定名、内部类
3. 工作原理：搜索 → 选择（如有多个） → 提取 → 反编译流程
4. 依赖要求：Java 8+、CFR（自动安装）
5. 使用示例：多个实际用例
6. 常见问题：找不到类、多个匹配、反编译失败等

---

### 任务 3：实现主入口脚本框架

**文件**: `claude/skills/java-class-explorer/run.sh`

**脚本框架**:

```bash
#!/bin/bash

# ============================================
# Java Class Explorer
# 探索 Java 类的完整源代码
# ============================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLASS_INPUT="$1"

# 配置
M2_REPO="${HOME}/.m2/repository"
CFR_JAR="${SCRIPT_DIR}/lib/cfr.jar"
CFR_URL="https://www.benf.org/other/cfr/cfr-0.152.jar"
CACHE_DIR="${SCRIPT_DIR}/cache"
TMP_DIR="/tmp/java-class-explorer"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印带颜色的消息
log_info() { echo -e "${GREEN}[INFO]${NC} $1" >&2; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1" >&2; }
log_error() { echo -e "${RED}[ERROR]${NC} $1" >&2; }

# 主函数
main() {
    # 参数检查
    if [[ -z "$CLASS_INPUT" ]]; then
        show_usage
        exit 1
    fi

    # TODO: 后续任务实现
    log_info "正在查找类: $CLASS_INPUT"
}

show_usage() {
    echo "Java Class Explorer - 探索 Java 类的完整源代码"
    echo ""
    echo "用法: $0 <类名>"
    echo ""
    echo "支持的输入格式:"
    echo "  简单类名:   JSON, Lists, BeanFactory"
    echo "  部分路径:   fastjson2.JSON, collect.Lists"
    echo "  全限定名:   com.alibaba.fastjson2.JSON"
    echo "  内部类:     Lists\$Partition 或 Lists.Partition"
    echo ""
    echo "示例:"
    echo "  $0 JSON"
    echo "  $0 com.google.common.collect.Lists"
    echo "  $0 Lists\$Partition"
}

main "$@"
```

---

### 任务 4：实现 CFR 下载安装

**添加到 run.sh 的函数**:

```bash
# 确保 CFR 反编译器已安装
ensure_cfr_installed() {
    if [[ ! -f "$CFR_JAR" ]]; then
        log_info "首次运行，正在下载 CFR 反编译器..."
        mkdir -p "$(dirname "$CFR_JAR")"

        if command -v curl &> /dev/null; then
            curl -L "$CFR_URL" -o "$CFR_JAR" --progress-bar
        elif command -v wget &> /dev/null; then
            wget "$CFR_URL" -O "$CFR_JAR"
        else
            log_error "需要 curl 或 wget 来下载 CFR"
            exit 1
        fi

        log_info "CFR 下载完成"
    fi
}
```

---

### 任务 5：实现灵活类名解析

**添加到 run.sh 的函数**:

```bash
# 判断输入类型
# 返回: "fqcn" (全限定名), "partial" (部分路径), "simple" (简单类名)
detect_input_type() {
    local input="$1"

    # 处理内部类: 将 Outer.Inner 转换为 Outer$Inner
    input="${input//\$/.}"

    # 计算点的数量
    local dot_count=$(echo "$input" | tr -cd '.' | wc -c)

    if [[ $dot_count -ge 3 ]]; then
        # 3个或更多点，认为是全限定名 (如 com.alibaba.fastjson2.JSON)
        echo "fqcn"
    elif [[ $dot_count -ge 1 ]]; then
        # 1-2个点，认为是部分路径 (如 fastjson2.JSON)
        echo "partial"
    else
        # 没有点，简单类名 (如 JSON)
        echo "simple"
    fi
}

# 标准化类名输入
# 将 Outer.Inner 形式的内部类转换为 Outer$Inner
normalize_class_input() {
    local input="$1"
    local input_type="$2"

    # 对于简单类名，检查是否包含内部类分隔符
    if [[ "$input_type" == "simple" && "$input" == *"."* ]]; then
        # 简单类名中的点是内部类分隔符，转换为 $
        echo "${input//./$}"
    else
        echo "$input"
    fi
}

# 将类名/路径转换为搜索模式
# 输入: JSON, fastjson2.JSON, com.alibaba.fastjson2.JSON
# 输出: 对应的 grep 搜索模式
build_search_pattern() {
    local input="$1"
    local input_type="$2"

    case "$input_type" in
        "fqcn")
            # 全限定名: 精确匹配
            # com.alibaba.fastjson2.JSON -> com/alibaba/fastjson2/JSON.class
            echo "^${input//./\/}.class\$"
            ;;
        "partial")
            # 部分路径: 后缀匹配
            # fastjson2.JSON -> */fastjson2/JSON.class
            echo "/${input//./\/}.class\$"
            ;;
        "simple")
            # 简单类名: 类名匹配
            # JSON -> */JSON.class (排除内部类)
            echo "/${input}.class\$"
            ;;
    esac
}
```

---

### 任务 6：实现 Maven 仓库搜索（精确+模糊）

**添加到 run.sh 的函数**:

```bash
# 搜索结果数组 (全局变量)
declare -a SEARCH_RESULTS=()

# 在 Maven 仓库中搜索匹配的类
# 参数: $1 = 搜索模式 (grep pattern)
# 结果存入 SEARCH_RESULTS 数组，格式: "全限定类名|jar路径"
search_classes_in_repo() {
    local pattern="$1"
    SEARCH_RESULTS=()

    log_info "在 Maven 仓库中搜索..."

    # 遍历所有 jar 文件
    local count=0
    local max_results=20  # 最多返回20个结果

    while IFS= read -r -d '' jar_file; do
        # 列出 jar 内容并匹配
        local matches=$(jar tf "$jar_file" 2>/dev/null | grep -E "$pattern" | grep -v '\$' || true)

        for class_file in $matches; do
            if [[ -n "$class_file" ]]; then
                # 转换路径为全限定类名: com/example/Foo.class -> com.example.Foo
                local fqcn="${class_file%.class}"
                fqcn="${fqcn//\//.}"

                SEARCH_RESULTS+=("${fqcn}|${jar_file}")
                ((count++))

                if [[ $count -ge $max_results ]]; then
                    log_warn "结果过多，仅显示前 $max_results 个"
                    return 0
                fi
            fi
        done
    done < <(find "$M2_REPO" -name "*.jar" \
        ! -name "*-sources.jar" \
        ! -name "*-javadoc.jar" \
        -print0 2>/dev/null)

    return 0
}

# 智能搜索: 根据输入类型选择搜索策略
smart_search() {
    local input="$1"
    local input_type="$2"

    local pattern=$(build_search_pattern "$input" "$input_type")

    log_info "搜索模式: $pattern"
    search_classes_in_repo "$pattern"

    # 如果是简单类名且没找到，尝试搜索内部类
    if [[ ${#SEARCH_RESULTS[@]} -eq 0 && "$input_type" == "simple" ]]; then
        log_info "尝试搜索内部类..."
        pattern="/[^/]*\\\$${input}.class\$"
        search_classes_in_repo "$pattern"
    fi
}

# 获取对应的 sources jar 路径
get_sources_jar() {
    local jar_file="$1"
    # file-1.0.jar -> file-1.0-sources.jar
    echo "${jar_file%.jar}-sources.jar"
}
```

---

### 任务 7：实现多结果交互选择

**添加到 run.sh 的函数**:

```bash
# 显示搜索结果并让用户选择
# 返回选中的 "全限定类名|jar路径"
select_from_results() {
    local result_count=${#SEARCH_RESULTS[@]}

    if [[ $result_count -eq 0 ]]; then
        return 1
    fi

    if [[ $result_count -eq 1 ]]; then
        # 只有一个结果，直接返回
        echo "${SEARCH_RESULTS[0]}"
        return 0
    fi

    # 多个结果，显示列表让用户选择
    echo "" >&2
    echo -e "${BLUE}找到 $result_count 个匹配的类:${NC}" >&2
    echo "" >&2

    local i=1
    for result in "${SEARCH_RESULTS[@]}"; do
        local fqcn="${result%%|*}"
        local jar_file="${result##*|}"
        local jar_name=$(basename "$jar_file")

        printf "  %2d. %-50s (%s)\n" "$i" "$fqcn" "$jar_name" >&2
        ((i++))
    done

    echo "" >&2

    # 读取用户选择
    local choice
    while true; do
        read -p "请输入序号选择 (1-$result_count): " choice >&2

        if [[ "$choice" =~ ^[0-9]+$ ]] && [[ $choice -ge 1 ]] && [[ $choice -le $result_count ]]; then
            echo "${SEARCH_RESULTS[$((choice-1))]}"
            return 0
        else
            echo "无效的选择，请输入 1 到 $result_count 之间的数字" >&2
        fi
    done
}
```

---

### 任务 8：实现源码提取

**添加到 run.sh 的函数**:

```bash
# 从 sources jar 提取 Java 源文件
# 参数: $1 = sources jar 路径, $2 = 类路径 (com/example/Foo)
# 返回: 提取的文件路径，失败返回空
extract_source_from_sources_jar() {
    local sources_jar="$1"
    local class_path="$2"
    local java_path="${class_path}.java"

    # 创建临时目录
    mkdir -p "$TMP_DIR"
    rm -rf "${TMP_DIR:?}"/*

    # 检查文件是否存在于 jar 中
    if ! jar tf "$sources_jar" 2>/dev/null | grep -q "^${java_path}$"; then
        return 1
    fi

    # 提取文件
    cd "$TMP_DIR"
    jar xf "$sources_jar" "$java_path"

    if [[ -f "$java_path" ]]; then
        echo "${TMP_DIR}/${java_path}"
        return 0
    fi

    return 1
}
```

---

### 任务 9：实现反编译逻辑

**添加到 run.sh 的函数**:

```bash
# 从 jar 提取 class 文件并反编译
# 参数: $1 = jar 路径, $2 = 类路径 (com/example/Foo)
# 返回: 反编译后的文件路径
extract_and_decompile() {
    local jar_file="$1"
    local class_path="$2"
    local class_file="${class_path}.class"

    # 确保 CFR 已安装
    ensure_cfr_installed

    # 创建临时目录
    mkdir -p "$TMP_DIR"
    rm -rf "${TMP_DIR:?}"/*

    # 提取 class 文件
    cd "$TMP_DIR"
    jar xf "$jar_file" "$class_file"

    if [[ ! -f "$class_file" ]]; then
        log_error "无法从 jar 中提取 class 文件"
        return 1
    fi

    # 使用 CFR 反编译
    log_info "正在反编译..."
    local output_file="${TMP_DIR}/decompiled.java"

    java -jar "$CFR_JAR" "$class_file" > "$output_file" 2>/dev/null

    if [[ -s "$output_file" ]]; then
        echo "$output_file"
        return 0
    fi

    log_error "反编译失败"
    return 1
}
```

---

### 任务 10：实现索引缓存

**添加到 run.sh 的函数**:

```bash
# 索引缓存文件
INDEX_FILE="${CACHE_DIR}/jar-index.txt"

# 检查缓存是否有效
is_cache_valid() {
    if [[ ! -f "$INDEX_FILE" ]]; then
        return 1
    fi

    # 检查缓存是否超过 24 小时
    local cache_time
    if [[ "$(uname)" == "Darwin" ]]; then
        cache_time=$(stat -f %m "$INDEX_FILE" 2>/dev/null)
    else
        cache_time=$(stat -c %Y "$INDEX_FILE" 2>/dev/null)
    fi

    local current_time=$(date +%s)
    local age=$((current_time - cache_time))

    if [[ $age -gt 86400 ]]; then
        return 1
    fi

    return 0
}

# 从缓存中查找
find_from_cache() {
    local pattern="$1"

    if [[ ! -f "$INDEX_FILE" ]]; then
        return 1
    fi

    # 缓存格式: 全限定类名|jar路径
    grep -E "$pattern" "$INDEX_FILE" 2>/dev/null || true
}

# 添加到缓存
add_to_cache() {
    local fqcn="$1"
    local jar_file="$2"

    mkdir -p "$CACHE_DIR"

    # 检查是否已存在
    if ! grep -q "^${fqcn}|" "$INDEX_FILE" 2>/dev/null; then
        echo "${fqcn}|${jar_file}" >> "$INDEX_FILE"
    fi
}
```

---

### 任务 11：添加错误处理和整合主流程

**更新 main 函数**:

```bash
main() {
    # 参数检查
    if [[ -z "$CLASS_INPUT" ]]; then
        show_usage
        exit 1
    fi

    # 检查 Maven 仓库是否存在
    if [[ ! -d "$M2_REPO" ]]; then
        log_error "Maven 本地仓库不存在: $M2_REPO"
        exit 1
    fi

    # 检查 Java 是否可用
    if ! command -v java &> /dev/null; then
        log_error "未找到 Java，请确保已安装 JDK"
        exit 1
    fi

    # 检测输入类型
    local input_type=$(detect_input_type "$CLASS_INPUT")
    log_info "输入类型: $input_type"

    # 标准化输入
    local normalized_input=$(normalize_class_input "$CLASS_INPUT" "$input_type")

    # 搜索类
    smart_search "$normalized_input" "$input_type"

    if [[ ${#SEARCH_RESULTS[@]} -eq 0 ]]; then
        log_error "未找到匹配的类: $CLASS_INPUT"
        echo ""
        echo "可能的原因:"
        echo "  1. 该类所属的依赖未下载到本地仓库"
        echo "  2. 类名拼写错误"
        echo ""
        echo "建议:"
        echo "  - 检查类名是否正确"
        echo "  - 在项目中添加该依赖并运行 mvn dependency:resolve"
        exit 1
    fi

    # 选择类（如果有多个结果）
    local selected=$(select_from_results)
    if [[ -z "$selected" ]]; then
        log_error "未选择任何类"
        exit 1
    fi

    local fqcn="${selected%%|*}"
    local jar_file="${selected##*|}"
    local class_path="${fqcn//./\/}"

    log_info "选中类: $fqcn"
    log_info "JAR 文件: $(basename "$jar_file")"

    # 添加到缓存
    add_to_cache "$fqcn" "$jar_file"

    # 检查是否有 sources jar
    local sources_jar=$(get_sources_jar "$jar_file")
    local source_file=""

    if [[ -f "$sources_jar" ]]; then
        log_info "找到源码包: $(basename "$sources_jar")"
        source_file=$(extract_source_from_sources_jar "$sources_jar" "$class_path")
    fi

    # 如果没有源码，进行反编译
    if [[ -z "$source_file" || ! -f "$source_file" ]]; then
        log_info "源码包不可用，正在反编译..."
        source_file=$(extract_and_decompile "$jar_file" "$class_path")
    fi

    if [[ -z "$source_file" || ! -f "$source_file" ]]; then
        log_error "无法获取类的源代码"
        exit 1
    fi

    # 输出源代码
    echo ""
    echo "// =========================================="
    echo "// Source: $(basename "$jar_file")"
    echo "// Class: $fqcn"
    echo "// =========================================="
    echo ""
    cat "$source_file"
}
```

---

## 测试计划

### 测试准备

确保本地 Maven 仓库有以下依赖（可通过运行项目的 `mvn dependency:resolve` 获取）：
- Guava (有 sources jar)
- Fastjson2 (可能没有 sources jar)

### 测试执行

```bash
SKILL_PATH="claude/skills/java-class-explorer/run.sh"

# T1: 全限定名 + 有源码
bash $SKILL_PATH com.google.common.collect.Lists

# T2: 全限定名 + 无源码（需反编译）
bash $SKILL_PATH com.alibaba.fastjson2.JSON

# T3: 简单类名（唯一匹配）
bash $SKILL_PATH ImmutableList

# T4: 简单类名（多个匹配，需选择）
bash $SKILL_PATH JSON

# T5: 部分路径
bash $SKILL_PATH collect.Lists

# T6: 内部类（$ 分隔）
bash $SKILL_PATH 'Lists$Partition'

# T7: 内部类（. 分隔）
bash $SKILL_PATH Lists.Partition

# T8: 不存在的类
bash $SKILL_PATH NonExistentClass
```

### 验收标准

1. T1/T2/T3/T5/T6/T7 应输出完整的 Java 源代码
2. T4 应显示多个匹配项并提示用户选择
3. T8 应显示"未找到类"的错误信息
4. 所有情况下不应出现脚本崩溃或未处理的异常
