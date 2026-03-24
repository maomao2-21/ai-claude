#!/bin/bash

# ============================================
# Java Class Explorer
# 探索 Java 类的完整源代码
#
# 优化策略：
# 1. 优先从当前 Maven 项目的依赖中搜索（快速）
# 2. 如果未找到，再搜索整个 ~/.m2/repository（慢）
# 3. 输出所有匹配的类到 Markdown 文件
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
OUTPUT_DIR="./docs"
MAX_INLINE_LINES=200

# 搜索结果数组
declare -a SEARCH_RESULTS=()

# ============================================
# 显示使用帮助
# ============================================
show_usage() {
    echo "Java Class Explorer - 探索 Java 类的完整源代码"
    echo ""
    echo "用法: $0 <类名>"
    echo ""
    echo "支持的输入格式:"
    echo "  简单类名:   JSON, Lists"
    echo "  部分路径:   fastjson2.JSON"
    echo "  全限定名:   com.alibaba.fastjson2.JSON"
    echo ""
    echo "示例:"
    echo "  $0 JSON"
    echo "  $0 com.google.common.collect.Lists"
}

# ============================================
# CFR 反编译器管理
# ============================================
ensure_cfr_installed() {
    if [[ ! -f "$CFR_JAR" ]]; then
        echo "下载 CFR 反编译器..." >&2
        mkdir -p "$(dirname "$CFR_JAR")"
        curl -sL "$CFR_URL" -o "$CFR_JAR"
    fi
}

# ============================================
# Maven 项目依赖获取
# ============================================
find_maven_project_root() {
    local dir="$PWD"
    while [[ "$dir" != "/" ]]; do
        [[ -f "$dir/pom.xml" ]] && { echo "$dir"; return 0; }
        dir=$(dirname "$dir")
    done
    return 1
}

get_project_classpath() {
    local project_root
    project_root=$(find_maven_project_root) || return 1

    local pom_hash
    pom_hash=$(md5 -q "$project_root/pom.xml" 2>/dev/null || md5sum "$project_root/pom.xml" 2>/dev/null | cut -d' ' -f1)
    local cache_file="${CACHE_DIR}/classpath-${pom_hash}.txt"

    if [[ -f "$cache_file" ]]; then
        local cache_age
        if [[ "$(uname)" == "Darwin" ]]; then
            cache_age=$(( $(date +%s) - $(stat -f %m "$cache_file") ))
        else
            cache_age=$(( $(date +%s) - $(stat -c %Y "$cache_file") ))
        fi
        [[ $cache_age -lt 3600 ]] && { cat "$cache_file"; return 0; }
    fi

    mkdir -p "$CACHE_DIR"
    local classpath
    if classpath=$(cd "$project_root" && mvn dependency:build-classpath -Dmdep.outputFile=/dev/stdout -q 2>/dev/null | grep -v '^\['); then
        echo "$classpath" > "$cache_file"
        echo "$classpath"
        return 0
    fi
    return 1
}

# ============================================
# 类名解析
# ============================================
detect_input_type() {
    local input="$1"
    local normalized="${input//\$/\.}"
    local dot_count=$(echo "$normalized" | tr -cd '.' | wc -c | tr -d ' ')

    if [[ $dot_count -ge 3 ]]; then
        echo "fqcn"
    elif [[ $dot_count -ge 1 ]]; then
        echo "partial"
    else
        echo "simple"
    fi
}

build_search_pattern() {
    local input="$1"
    local input_type="$2"
    local path_input
    path_input=$(echo "$input" | tr '.' '/')

    case "$input_type" in
        "fqcn") echo "^${path_input}\\.class$" ;;
        "partial") echo ".*/${path_input}\\.class$" ;;
        "simple")
            if [[ "$input" == *'$'* ]]; then
                echo ".*/${input}\\.class$"
            else
                echo ".*/[^$]*${input}\\.class$"
            fi
            ;;
    esac
}

# ============================================
# 搜索功能
# ============================================
search_classes_in_jars() {
    local pattern="$1"
    local jar_list="$2"
    local max_results="${3:-20}"
    local count=0

    local jar_file_list="${TMP_DIR}/jars.txt"
    local seen_file="${TMP_DIR}/seen.txt"
    mkdir -p "$TMP_DIR"
    echo "$jar_list" | tr ':' '\n' | grep -v '\-sources\.jar$' | grep -v '\-javadoc\.jar$' | sort -u > "$jar_file_list"
    > "$seen_file"

    while IFS= read -r jar_file; do
        [[ ! -f "$jar_file" ]] && continue
        local matches
        matches=$(zipinfo -1 "$jar_file" 2>/dev/null | grep -E "$pattern" || true)

        while IFS= read -r class_file; do
            if [[ -n "$class_file" ]]; then
                local fqcn="${class_file%.class}"
                fqcn="${fqcn//\//.}"
                if ! grep -qxF "$fqcn" "$seen_file" 2>/dev/null; then
                    echo "$fqcn" >> "$seen_file"
                    SEARCH_RESULTS+=("${fqcn}|${jar_file}")
                    ((count++))
                    [[ $count -ge $max_results ]] && return 0
                fi
            fi
        done <<< "$matches"
    done < "$jar_file_list"
}

search_classes_in_repo() {
    local pattern="$1"
    local count=0
    local max_results=20

    while IFS= read -r -d '' jar_file; do
        local matches
        matches=$(zipinfo -1 "$jar_file" 2>/dev/null | grep -E "$pattern" || true)

        while IFS= read -r class_file; do
            if [[ -n "$class_file" ]]; then
                local fqcn="${class_file%.class}"
                fqcn="${fqcn//\//.}"
                SEARCH_RESULTS+=("${fqcn}|${jar_file}")
                ((count++))
                [[ $count -ge $max_results ]] && return 0
            fi
        done <<< "$matches"
    done < <(find "$M2_REPO" -name "*.jar" ! -name "*-sources.jar" ! -name "*-javadoc.jar" -print0 2>/dev/null)
}

smart_search() {
    local input="$1"
    local input_type="$2"
    local pattern
    pattern=$(build_search_pattern "$input" "$input_type")

    SEARCH_RESULTS=()

    local project_classpath
    if project_classpath=$(get_project_classpath 2>/dev/null); then
        search_classes_in_jars "$pattern" "$project_classpath"
    fi

    [[ ${#SEARCH_RESULTS[@]} -eq 0 ]] && search_classes_in_repo "$pattern"

    if [[ ${#SEARCH_RESULTS[@]} -eq 0 && "$input_type" == "simple" && "$input" != *'$'* ]]; then
        pattern=".*\\\$${input}\\.class$"
        [[ -n "$project_classpath" ]] && search_classes_in_jars "$pattern" "$project_classpath"
        [[ ${#SEARCH_RESULTS[@]} -eq 0 ]] && search_classes_in_repo "$pattern"
    fi
}

get_sources_jar() {
    echo "${1%.jar}-sources.jar"
}

# ============================================
# 源码提取
# ============================================
extract_source_from_sources_jar() {
    local sources_jar="$1"
    local class_path="$2"
    local java_path="${class_path}.java"

    mkdir -p "$TMP_DIR"
    jar tf "$sources_jar" 2>/dev/null | grep -q "^${java_path}$" || return 1
    (cd "$TMP_DIR" && jar xf "$sources_jar" "$java_path")
    [[ -f "${TMP_DIR}/${java_path}" ]] && echo "${TMP_DIR}/${java_path}"
}

extract_and_decompile() {
    local jar_file="$1"
    local class_path="$2"
    local class_file="${class_path}.class"

    ensure_cfr_installed
    mkdir -p "$TMP_DIR"
    (cd "$TMP_DIR" && jar xf "$jar_file" "$class_file")
    [[ ! -f "${TMP_DIR}/${class_file}" ]] && return 1

    local output_file="${TMP_DIR}/decompiled.java"
    java -jar "$CFR_JAR" "${TMP_DIR}/${class_file}" > "$output_file" 2>/dev/null
    [[ -s "$output_file" ]] && echo "$output_file"
}

get_class_source() {
    local fqcn="$1"
    local jar_file="$2"
    local class_path
    class_path=$(echo "$fqcn" | tr '.' '/')

    local sources_jar
    sources_jar=$(get_sources_jar "$jar_file")
    local source_file=""

    [[ -f "$sources_jar" ]] && source_file=$(extract_source_from_sources_jar "$sources_jar" "$class_path" 2>/dev/null) || true
    [[ -z "$source_file" || ! -f "$source_file" ]] && source_file=$(extract_and_decompile "$jar_file" "$class_path" 2>/dev/null) || true

    if [[ -n "$source_file" && -f "$source_file" ]]; then
        cat "$source_file"
    else
        echo "// 无法获取源码: $fqcn"
    fi
}

# ============================================
# 主函数
# ============================================
main() {
    [[ -z "$CLASS_INPUT" ]] && { show_usage; exit 1; }
    [[ ! -d "$M2_REPO" ]] && { echo "Maven 仓库不存在: $M2_REPO"; exit 1; }
    command -v java &> /dev/null || { echo "未找到 Java"; exit 1; }

    local input_type
    input_type=$(detect_input_type "$CLASS_INPUT")
    smart_search "$CLASS_INPUT" "$input_type"

    if [[ ${#SEARCH_RESULTS[@]} -eq 0 ]]; then
        echo "未找到匹配的类: $CLASS_INPUT"
        exit 1
    fi

    # 输出到文件
    mkdir -p "$OUTPUT_DIR"
    local output_file="${OUTPUT_DIR}/java-sources-${CLASS_INPUT}.md"
    local result_count=${#SEARCH_RESULTS[@]}

    {
        echo "# Java Class Explorer: ${CLASS_INPUT}"
        echo ""
        echo "找到 ${result_count} 个匹配的类"
        echo ""

        local i=1
        for result in "${SEARCH_RESULTS[@]}"; do
            local fqcn="${result%%|*}"
            local jar_file="${result##*|}"
            local jar_name
            jar_name=$(basename "$jar_file")

            echo "---"
            echo ""
            echo "## ${i}. ${fqcn}"
            echo ""
            echo "> Source: \`${jar_name}\`"
            echo ""
            echo "\`\`\`java"
            get_class_source "$fqcn" "$jar_file"
            echo "\`\`\`"
            echo ""
            ((i++))
        done
    } > "$output_file"

    # 检查行数决定输出方式
    local line_count
    line_count=$(wc -l < "$output_file" | tr -d ' ')

    if [[ $line_count -le $MAX_INLINE_LINES ]]; then
        cat "$output_file"
    else
        echo "输出文件: ${output_file} (${line_count} 行)"
        echo ""
        head -10 "$output_file"
        echo "..."
        echo ""
        echo "请使用 Read 工具查看完整内容"
    fi
}

main "$@"
