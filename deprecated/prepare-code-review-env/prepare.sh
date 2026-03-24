#!/bin/bash

# 代码审查环境准备脚本 (macOS/Linux)
# 智能处理分支切换、代码同步和变更管理

set -e  # 遇到错误立即退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 全局变量
CURRENT_BRANCH=""
DEFAULT_BRANCH=""
STASHED=false
STASH_ID=""
OPERATION_LOG=()

# 超时配置（秒），可通过环境变量覆盖
GIT_TIMEOUT=${GIT_TIMEOUT:-60}

# 日志函数
log() {
    echo "$1"
    OPERATION_LOG+=("$1")
}

error() {
    echo -e "${RED}❌ $1${NC}" >&2
    OPERATION_LOG+=("❌ $1")
}

success() {
    echo -e "${GREEN}✅ $1${NC}"
    OPERATION_LOG+=("✅ $1")
}

warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
    OPERATION_LOG+=("⚠️  $1")
}

info() {
    echo -e "${BLUE}📍 $1${NC}"
    OPERATION_LOG+=("📍 $1")
}

# 检查是否在Git仓库中
check_git_repository() {
    if ! git rev-parse --git-dir > /dev/null 2>&1; then
        error "当前目录不是Git仓库"
        exit 1
    fi
}

# 检查Git命令是否可用
check_git_available() {
    if ! command -v git &> /dev/null; then
        error "Git未安装或不在PATH中"
        exit 1
    fi
}

# 检查网络连接
check_network() {
    if ! ping -c 1 -W 5 8.8.8.8 > /dev/null 2>&1; then
        warning "网络连接可能有问题，pull操作可能会失败"
    fi
}

# 跨平台超时执行函数（兼容 macOS 和 Linux）
# 使用方法: run_with_timeout <超时秒数> <命令...>
# 返回值: 0=成功, 124=超时, 其他=命令失败
run_with_timeout() {
    local timeout_seconds=$1
    shift
    local cmd="$@"
    
    # 优先使用 timeout 命令（Linux）或 gtimeout（macOS with coreutils）
    if command -v timeout &> /dev/null; then
        timeout "$timeout_seconds" $cmd
        return $?
    elif command -v gtimeout &> /dev/null; then
        gtimeout "$timeout_seconds" $cmd
        return $?
    fi
    
    # 回退方案：使用后台进程实现超时（纯 bash 兼容）
    (
        $cmd
    ) &
    local pid=$!
    
    # 等待进程完成或超时
    local count=0
    while [ $count -lt $timeout_seconds ]; do
        if ! kill -0 $pid 2>/dev/null; then
            # 进程已结束，获取退出码
            wait $pid
            return $?
        fi
        sleep 1
        ((count++))
    done
    
    # 超时，终止进程
    kill -9 $pid 2>/dev/null
    wait $pid 2>/dev/null
    return 124  # 超时返回码
}

# 获取当前分支
get_current_branch() {
    CURRENT_BRANCH=$(git branch --show-current 2>/dev/null || git rev-parse --abbrev-ref HEAD)
    if [ -z "$CURRENT_BRANCH" ]; then
        error "无法获取当前分支信息"
        exit 1
    fi
    log "当前分支: $CURRENT_BRANCH"
}

# 获取默认分支
get_default_branch() {
    # 方法1：通过remote show获取
    DEFAULT_BRANCH=$(git remote show origin 2>/dev/null | grep 'HEAD branch' | cut -d' ' -f5)

    # 如果方法1失败，尝试其他方法
    if [ -z "$DEFAULT_BRANCH" ]; then
        # 方法2：检查常见的默认分支名称（远程）
        for branch in main master develop; do
            if git show-ref --verify --quiet refs/remotes/origin/"$branch"; then
                DEFAULT_BRANCH="$branch"
                break
            fi
        done
    fi

    # 如果远程方法都失败，尝试本地分支
    if [ -z "$DEFAULT_BRANCH" ]; then
        # 方法3：检查常见的默认分支名称（本地）
        for branch in main master develop; do
            if git show-ref --verify --quiet refs/heads/"$branch"; then
                DEFAULT_BRANCH="$branch"
                break
            fi
        done
    fi

    # 如果还是失败，使用当前已知的分支
    if [ -z "$DEFAULT_BRANCH" ]; then
        warning "无法确定默认分支，使用'master'作为默认分支"
        DEFAULT_BRANCH="master"
    fi

    log "默认分支: $DEFAULT_BRANCH"
}

# 检查是否有未提交的变更
check_uncommitted_changes() {
    # 检查工作区和暂存区的变更
    if ! git diff-index --quiet HEAD -- 2>/dev/null || ! git diff-files --quiet 2>/dev/null; then
        return 0  # 有变更
    fi
    return 1  # 无变更
}

# Stash操作
stash_changes() {
    if check_uncommitted_changes; then
        log "发现未提交的更改，正在stash..."

        # 创建stash并获取stash ID
        STASH_ID=$(git stash push -m "Auto-stashed by code review before analysis" --include-untracked 2>/dev/null | grep -o 'stash@{[0-9]*}' || echo "stash@{0}")
        STASHED=true

        # 验证stash是否成功
        if git stash list | grep -q "$STASH_ID"; then
            log "Stash成功: $STASH_ID"
        else
            error "Stash操作失败"
            exit 1
        fi
    else
        log "没有未提交的更改需要stash"
        STASHED=false
    fi
}

# 拉取最新代码（带超时保护）
pull_latest_code() {
    local branch="$1"

    # 检查是否有远程仓库
    if ! git remote | grep -q origin; then
        warning "没有远程仓库，跳过拉取最新代码"
        return 0
    fi

    log "拉取 $branch 分支的最新代码...（超时: ${GIT_TIMEOUT}秒）"

    # 先fetch确保本地引用最新（带超时）
    local fetch_result
    run_with_timeout $GIT_TIMEOUT git fetch origin "$branch" --quiet 2>/dev/null
    fetch_result=$?

    if [ $fetch_result -eq 124 ]; then
        warning "Fetch操作超时（${GIT_TIMEOUT}秒），尝试直接pull..."
    elif [ $fetch_result -ne 0 ]; then
        warning "Fetch操作失败，尝试直接pull..."
    fi

    # 执行pull操作（带超时）
    local pull_result
    run_with_timeout $GIT_TIMEOUT git pull origin "$branch" --quiet 2>/dev/null
    pull_result=$?

    if [ $pull_result -eq 124 ]; then
        warning "Pull操作超时（${GIT_TIMEOUT}秒），可能存在网络问题"
        warning "代码可能不是最新，建议检查网络后重试"
    elif [ $pull_result -ne 0 ]; then
        warning "Pull操作遇到问题，可能存在冲突或网络问题"
        # 继续执行，让用户知道有潜在问题
    else
        log "成功拉取 $branch 分支最新代码"
    fi
}

# 切换分支
switch_branch() {
    local target_branch="$1"

    log "切换到 $target_branch 分支..."

    if ! git checkout "$target_branch" --quiet 2>/dev/null; then
        error "切换到 $target_branch 分支失败"
        return 1
    fi

    log "成功切换到 $target_branch 分支"
}

# 恢复stash
restore_stash() {
    if [ "$STASHED" = true ] && [ -n "$STASH_ID" ]; then
        log "恢复之前stash的更改..."

        # 尝试应用stash
        if git stash pop "$STASH_ID" --quiet 2>/dev/null; then
            log "成功恢复stash的更改"
        else
            # 如果有冲突，优先保留本地变更
            warning "Stash应用时遇到冲突，优先保留本地变更..."
            if git stash apply "$STASH_ID" --index --quiet 2>/dev/null; then
                log "成功应用stash（保留本地变更）"
            else
                error "无法恢复stash的更改，请手动处理"
                log "可以使用 'git stash list' 查看stash列表"
                log "使用 'git stash pop' 手动恢复更改"
                return 1
            fi
        fi
    fi
}

# 回滚操作
rollback_operations() {
    log "开始回滚操作..."

    # 尝试回到原始分支
    if [ -n "$CURRENT_BRANCH" ]; then
        log "切换回原分支: $CURRENT_BRANCH"
        git checkout "$CURRENT_BRANCH" --quiet 2>/dev/null || true
    fi

    # 如果stash了但操作失败，保留stash让用户手动处理
    if [ "$STASHED" = true ]; then
        warning "操作过程中出现错误，stash的更改已保留"
        log "请使用 'git stash pop' 手动恢复更改"
    fi
}

# 判断文件是否是需要获取内容的代码文件
# 返回值: 0=需要获取内容, 1=不需要获取内容
is_code_file() {
    local file="$1"

    # 检查扩展名
    case "$file" in
        *.java|*.py|*.js|*.ts|*.xml)
            # 检查是否为测试文件
            if [[ "$file" =~ [Tt][Ee][Ss][Tt] ]]; then
                return 1  # 测试文件，不需要获取内容
            else
                return 0  # 需要获取内容
            fi
            ;;
        *)
            return 1  # 非代码文件，不需要获取内容
            ;;
    esac
}

# 生成代码变更摘要（比较当前分支与默认分支）
generate_diff_summary() {
    log "生成代码变更摘要..."

    # 获取当前分支与默认分支的diff统计
    local diff_stats
    diff_stats=$(git diff --stat --shortstat "$DEFAULT_BRANCH"..."$CURRENT_BRANCH" 2>/dev/null || echo "无变更")

    echo ""
    echo "📊 代码变更摘要 (${CURRENT_BRANCH} ← ${DEFAULT_BRANCH}):"

    # 如果有变更，显示详细统计
    if [ "$diff_stats" != "无变更" ]; then
        # 获取修改的文件列表
        local file_changes
        file_changes=$(git diff --name-status "$DEFAULT_BRANCH"..."$CURRENT_BRANCH" 2>/dev/null || true)

        if [ -n "$file_changes" ]; then
            local code_files_count=0
            local test_files_count=0
            local other_files_count=0

            echo "$file_changes" | while read -r line; do
                local status=$(echo "$line" | cut -f1)
                local file=$(echo "$line" | cut -f2)

                # 判断文件类型
                if [[ "$file" =~ [Tt][Ee][Ss][Tt] ]]; then
                    case "$status" in
                        "A") echo "  🧪 新增测试文件: $file" ;;
                        "M") echo "  🧪 修改测试文件: $file" ;;
                        "D") echo "  🧪 删除测试文件: $file" ;;
                        "R") echo "  🧪 重命名测试文件: $file" ;;
                        *) echo "  🧪 $file" ;;
                    esac
                elif is_code_file "$file"; then
                    case "$status" in
                        "A") echo "  ➕ 新增代码文件: $file" ;;
                        "M") echo "  📝 修改代码文件: $file" ;;
                        "D") echo "  ❌ 删除代码文件: $file" ;;
                        "R") echo "  🔄 重命名代码文件: $file" ;;
                        *) echo "  📄 $file" ;;
                    esac
                else
                    case "$status" in
                        "A") echo "  📄 新增其他文件: $file" ;;
                        "M") echo "  📄 修改其他文件: $file" ;;
                        "D") echo "  📄 删除其他文件: $file" ;;
                        "R") echo "  📄 重命名其他文件: $file" ;;
                        *) echo "  📄 $file" ;;
                    esac
                fi
            done
        fi

        # 显示统计信息
        echo ""
        echo "📈 统计: $diff_stats"
    else
        echo "  无代码变更"
    fi

    echo ""
}

# 完整的代码变更内容（比较当前分支与默认分支）
generate_full_diff() {
    echo ""
    echo "📋 代码文件变更内容 (${CURRENT_BRANCH} ← ${DEFAULT_BRANCH}):"
    echo "─────────────────────────────────"

    local has_code_files=false
    local max_lines=1000  # 每个文件最多显示1000行

    # 遍历所有变更的文件（带状态）
    git diff --name-status "$DEFAULT_BRANCH"..."$CURRENT_BRANCH" 2>/dev/null | while IFS=$'\t' read -r status file; do
        # 只处理代码文件
        if ! is_code_file "$file"; then
            continue
        fi

        has_code_files=true
        echo ""

        # 根据文件状态显示不同的标识
        case "$status" in
            A)  echo "📄 文件: $file [新增]" ;;
            M)  echo "📄 文件: $file [修改]" ;;
            D)  echo "📄 文件: $file [删除]" ;;
            R*) echo "📄 文件: $file [重命名]" ;;
            *)  echo "📄 文件: $file [$status]" ;;
        esac

        echo "─────────────────────────────────"

        # 根据文件状态选择不同的处理方式
        case "$status" in
            A)  # 新增文件 - 直接cat文件内容
                if [ ! -f "$file" ]; then
                    echo "文件不存在或无法访问"
                else
                    local total_lines=$(wc -l < "$file" 2>/dev/null || echo "0")

                    if [ "$total_lines" -gt "$max_lines" ]; then
                        warning "⚠️  该文件共 ${total_lines} 行，超过 ${max_lines} 行限制"
                        echo "📝 只显示前 ${max_lines} 行内容"
                        echo ""
                        head -n "$max_lines" "$file"
                        echo ""
                        echo "💡 查看完整文件: cat \"$file\""
                    else
                        cat "$file"
                    fi
                fi
                ;;

            M|D|R*)  # 修改/删除/重命名文件 - 使用git diff
                # 先计算diff行数
                local diff_line_count
                diff_line_count=$(git diff "$DEFAULT_BRANCH"..."$CURRENT_BRANCH" -- "$file" 2>/dev/null | wc -l)

                if [ "$diff_line_count" -eq 0 ]; then
                    echo "无变更内容"
                elif [ "$diff_line_count" -gt "$max_lines" ]; then
                    warning "⚠️  该文件的diff共 ${diff_line_count} 行，超过 ${max_lines} 行限制"
                    echo "📝 只显示前 ${max_lines} 行diff内容"
                    echo ""
                    git diff --color=always "$DEFAULT_BRANCH"..."$CURRENT_BRANCH" -- "$file" 2>/dev/null | head -n "$max_lines"
                    echo ""
                    echo "💡 查看完整diff: git diff $DEFAULT_BRANCH...$CURRENT_BRANCH -- \"$file\""
                else
                    git diff --color=always "$DEFAULT_BRANCH"..."$CURRENT_BRANCH" -- "$file" 2>/dev/null
                fi
                ;;

            *)  # 其他状态
                echo "未知文件状态: $status"
                ;;
        esac

        echo "─────────────────────────────────"
    done

    if [ "$has_code_files" = "false" ]; then
        echo "无需要获取内容的代码文件变更"
        echo "（测试文件和其他文件变更已在摘要中显示）"
    fi

    echo ""
}

# 显示操作日志
show_operation_log() {
    if [ ${#OPERATION_LOG[@]} -gt 0 ]; then
        echo ""
        echo "📝 操作日志:"
        for log_entry in "${OPERATION_LOG[@]}"; do
            echo "  $log_entry"
        done
        echo ""
    fi
}

# 清理函数
cleanup() {
    local exit_code=$?
    if [ $exit_code -ne 0 ]; then
        error "脚本执行失败，正在回滚..."
        rollback_operations
        show_operation_log
        exit $exit_code
    fi
}

# 设置错误处理
trap cleanup EXIT

# 主执行流程
main() {
    echo "🚀 开始准备代码审查环境..."
    echo ""

    # 预检查
    check_git_available
    check_git_repository
    check_network

    # 获取分支信息
    get_current_branch
    get_default_branch

    # 检查是否已在默认分支
    if [ "$CURRENT_BRANCH" = "$DEFAULT_BRANCH" ]; then
        warning "当前已在默认分支上，直接拉取最新代码..."
        pull_latest_code "$DEFAULT_BRANCH"
    else
        # Stash未提交的变更
        stash_changes

        # 切换到默认分支并拉取最新代码
        switch_branch "$DEFAULT_BRANCH"
        pull_latest_code "$DEFAULT_BRANCH"

        # 切换回原分支
        switch_branch "$CURRENT_BRANCH"

        # 恢复stash的更改
        restore_stash
    fi

    # 生成报告
    success "代码审查环境准备完成！"

    # 显示变更摘要和完整diff
    generate_diff_summary
    generate_full_diff

    # 显示操作日志（如果需要详细信息）
    if [ "$1" = "--verbose" ]; then
        show_operation_log
    fi

    echo "🎉 现在可以安全地进行代码审查了！"
}

# 解析命令行参数
case "${1:-}" in
    --help|-h)
        echo "代码审查环境准备脚本"
        echo ""
        echo "用法: $0 [--verbose] [--help]"
        echo ""
        echo "选项:"
        echo "  --verbose     显示详细操作日志"
        echo "  --help        显示此帮助信息"
        echo ""
        echo "功能:"
        echo "  • 自动stash未提交的变更"
        echo "  • 切换到默认分支并拉取最新代码"
        echo "  • 返回原分支并恢复变更"
        echo "  • 生成代码变更报告"
        exit 0
        ;;
    *)
        main "$@"
        ;;
esac