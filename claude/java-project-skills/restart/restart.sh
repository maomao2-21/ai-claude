#!/bin/bash
# ==============================================================================
# Spring Boot 应用启动脚本
# 用法: ./restart.sh [options]
#
# 选项:
#   -p, --profile <profile>      Spring配置环境 (默认: dev)
#   -P, --port <port>            应用端口 (默认: 8080)
#   -g, --group <group>          Dubbo provider分组 (默认: local)
#   -d, --debug <port>           Debug端口 (默认: 5050)
#   -j, --jar <path>             JAR文件路径 (默认: 自动发现)
#   -m, --memory <max>           最大堆内存 (默认: 1024m)
#   -k, --kill-only              仅终止进程，不启动
#   -f, --foreground             前台运行（不使用nohup）
#   -h, --help                   显示帮助信息
# ==============================================================================

set -e

# 默认参数
PROFILE="dev"
PORT="8080"
DUBBO_GROUP="local"
DEBUG_PORT="5050"
JAR_PATH=""
MAX_MEMORY="1024m"
MIN_MEMORY="512m"
KILL_ONLY=false
FOREGROUND=false

# 脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# 项目根目录 (skills目录的上三级)
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

show_help() {
    cat << EOF
Spring Boot 应用启动脚本

用法: $0 [options]

选项:
  -p, --profile <profile>      Spring配置环境 (默认: dev)
                               可选值: dev, dev2, dev3, dev4, qa, product
  -P, --port <port>            应用端口 (默认: 8080)
  -g, --group <group>          Dubbo provider分组 (默认: local)
  -d, --debug <port>           Debug端口 (默认: 5050)
  -j, --jar <path>             JAR文件路径 (默认: 自动发现)
  -m, --memory <max>           最大堆内存 (默认: 1024m)
  -k, --kill-only              仅终止进程，不启动
  -f, --foreground             前台运行（不使用nohup）
  -h, --help                   显示帮助信息

示例:
  $0                           # 使用默认参数启动
  $0 -p qa -P 9090             # 使用qa环境，端口9090
  $0 --profile product         # 使用生产环境配置
  $0 -k                        # 仅终止当前运行的进程
  $0 -f                        # 前台运行（调试用）

EOF
}

# 解析命令行参数
while [[ $# -gt 0 ]]; do
    case $1 in
        -p|--profile)
            PROFILE="$2"
            shift 2
            ;;
        -P|--port)
            PORT="$2"
            shift 2
            ;;
        -g|--group)
            DUBBO_GROUP="$2"
            shift 2
            ;;
        -d|--debug)
            DEBUG_PORT="$2"
            shift 2
            ;;
        -j|--jar)
            JAR_PATH="$2"
            shift 2
            ;;
        -m|--memory)
            MAX_MEMORY="$2"
            shift 2
            ;;
        -k|--kill-only)
            KILL_ONLY=true
            shift
            ;;
        -f|--foreground)
            FOREGROUND=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            log_error "未知参数: $1"
            show_help
            exit 1
            ;;
    esac
done

# 查找JAR文件
find_jar() {
    if [[ -n "$JAR_PATH" ]]; then
        if [[ -f "$JAR_PATH" ]]; then
            echo "$JAR_PATH"
            return 0
        else
            log_error "指定的JAR文件不存在: $JAR_PATH"
            return 1
        fi
    fi

    # 按优先级查找JAR文件
    local search_paths=(
        "$PROJECT_ROOT/target"
        "$PROJECT_ROOT/starter/target"
    )

    for path in "${search_paths[@]}"; do
        if [[ -d "$path" ]]; then
            # 查找非 -sources.jar 和非 -original.jar 的主JAR文件
            local jar=$(find "$path" -maxdepth 1 -name "*.jar" -type f \
                ! -name "*-sources.jar" \
                ! -name "*-original.jar" \
                ! -name "*-javadoc.jar" \
                2>/dev/null | head -1)
            if [[ -n "$jar" ]]; then
                echo "$jar"
                return 0
            fi
        fi
    done

    # 最后尝试在整个项目中查找
    local jar=$(find "$PROJECT_ROOT" -path "*/target/*.jar" -type f \
        ! -name "*-sources.jar" \
        ! -name "*-original.jar" \
        ! -name "*-javadoc.jar" \
        2>/dev/null | head -1)
    if [[ -n "$jar" ]]; then
        echo "$jar"
        return 0
    fi

    return 1
}

# 终止占用端口的进程
kill_process_on_port() {
    local port=$1
    log_step "检查端口 $port 占用情况..."

    local pids=$(lsof -ti :$port 2>/dev/null || true)
    if [[ -n "$pids" ]]; then
        log_warn "发现端口 $port 被以下进程占用: $pids"
        for pid in $pids; do
            log_info "终止进程 $pid..."
            kill -9 $pid 2>/dev/null || true
        done
        sleep 1
        log_info "进程已终止"
    else
        log_info "端口 $port 未被占用"
    fi
}

# 主逻辑
main() {
    log_info "项目根目录: $PROJECT_ROOT"

    # 终止端口进程
    kill_process_on_port $PORT

    if [[ "$KILL_ONLY" == true ]]; then
        log_info "仅终止进程模式，退出"
        exit 0
    fi

    # 查找JAR文件
    log_step "查找JAR文件..."
    JAR_PATH=$(find_jar)
    if [[ -z "$JAR_PATH" ]]; then
        log_error "未找到JAR文件！请先运行: mvn clean package -DskipTests"
        exit 1
    fi
    log_info "使用JAR文件: $JAR_PATH"

    # 构建启动命令
    JAVA_OPTS=(
        "-server"
        "-Xms${MIN_MEMORY}"
        "-Xmx${MAX_MEMORY}"
        "-Dspring.profiles.active=${PROFILE}"
        "-Dserver.port=${PORT}"
        "-Ddubbo.provider.group=${DUBBO_GROUP}"
        "-Ddubbo.registry.register=true"
        "-Xdebug"
        "-Xrunjdwp:transport=dt_socket,server=y,suspend=n,address=${DEBUG_PORT}"
    )

    # 显示启动参数
    echo ""
    log_info "========== 启动参数 =========="
    log_info "Profile:     ${PROFILE}"
    log_info "Port:        ${PORT}"
    log_info "Dubbo Group: ${DUBBO_GROUP}"
    log_info "Debug Port:  ${DEBUG_PORT}"
    log_info "Memory:      ${MIN_MEMORY} - ${MAX_MEMORY}"
    log_info "JAR Path:    ${JAR_PATH}"
    log_info "=============================="
    echo ""

    # 启动应用
    log_step "启动应用..."
    cd "$PROJECT_ROOT"

    if [[ "$FOREGROUND" == true ]]; then
        log_info "前台运行模式..."
        java "${JAVA_OPTS[@]}" -jar "$JAR_PATH"
    else
        log_info "后台运行模式..."
        nohup java "${JAVA_OPTS[@]}" -jar "$JAR_PATH" > /dev/null 2>&1 &
        local new_pid=$!
        sleep 2

        if ps -p $new_pid > /dev/null 2>&1; then
            log_info "应用已启动，PID: $new_pid"
            log_info "查看日志: tail -f $PROJECT_ROOT/logs/*.log"
            log_info "远程调试: 连接到 localhost:${DEBUG_PORT}"
        else
            log_error "应用启动失败，请检查日志"
            exit 1
        fi
    fi
}

main
