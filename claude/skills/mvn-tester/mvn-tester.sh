#!/bin/bash
# ==============================================================================
# Maven 测试运行脚本（简化版）
# 用法: ./mvn-tester.sh [options] <test-class>
#
# 选项:
#   -p, --profile <profile>      Spring配置环境 (默认: dev2)
#   -g, --group <group>          Dubbo provider group (默认: local-test)
#   -h, --help                   显示帮助信息
#
# 示例:
#   mvn-tester.sh OrderServiceTest
#   mvn-tester.sh -p dev3 OrderServiceIntegrationTest
# ==============================================================================

set -e

# 默认参数
PROFILE="dev2"
DUBBO_GROUP="local-test"
TEST_CLASS=""

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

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

# ==============================================================================
# 项目根目录检测：向上查找 pom.xml
# ==============================================================================
find_project_root() {
    local current_dir="${1:-$(pwd)}"
    while [[ "$current_dir" != "/" ]]; do
        if [[ -f "$current_dir/pom.xml" ]]; then
            # 检查是否有父 pom.xml （多模块项目）
            local parent_dir=$(dirname "$current_dir")
            if [[ -f "$parent_dir/pom.xml" ]]; then
                # 继续向上查找
                current_dir="$parent_dir"
                continue
            fi
            echo "$current_dir"
            return 0
        fi
        current_dir=$(dirname "$current_dir")
    done
    echo "$(pwd)"
    return 1
}

# ==============================================================================
# 检测 starter module：查找 *Application.java 所在的模块
# ==============================================================================
detect_starter_module() {
    local project_root="$1"
    
    # 查找 *Application.java 文件
    local app_file=$(find "$project_root" -name "*Application.java" -path "*/src/main/java/*" -not -path "*/target/*" 2>/dev/null | head -1)
    
    if [[ -n "$app_file" ]]; then
        # 从文件路径提取模块名
        # 例如: /path/to/project/starter/src/main/java/.../Application.java -> starter
        local relative_path="${app_file#$project_root/}"
        local module_name=$(echo "$relative_path" | cut -d'/' -f1)
        
        # 确保这是一个有效的模块（有 pom.xml）
        if [[ -f "$project_root/$module_name/pom.xml" ]]; then
            echo "$module_name"
            return 0
        fi
    fi
    
    return 1
}

show_help() {
    cat << 'EOF'
Maven 测试运行脚本（简化版）

用法: mvn-tester.sh [options] <test-class>

选项:
  -p, --profile <profile>      Spring配置环境 (默认: dev2)
  -g, --group <group>          Dubbo provider group (默认: local-test)
  -h, --help                   显示帮助信息

说明:
  - 自动检测 starter 模块（通过查找 *Application.java）
  - 自动在 starter 模块中运行测试（如果存在）
  - 支持单元测试和集成测试，统一使用相同命令

示例:
  mvn-tester.sh OrderServiceTest
  mvn-tester.sh OrderStatusMonitorTaskIntegrationTest
  mvn-tester.sh -p dev3 OrderServiceTest
  mvn-tester.sh -p qa -g my-group OrderServiceTest

EOF
}

# 解析命令行参数
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -p|--profile)
                PROFILE="$2"
                shift 2
                ;;
            -g|--group)
                DUBBO_GROUP="$2"
                shift 2
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            -*)
                log_error "未知参数: $1"
                show_help
                exit 1
                ;;
            *)
                if [[ -z "$TEST_CLASS" ]]; then
                    TEST_CLASS="$1"
                else
                    log_error "多余的参数: $1"
                    exit 1
                fi
                shift
                ;;
        esac
    done
}

# ==============================================================================
# 主逻辑
# ==============================================================================
main() {
    parse_args "$@"

    # 验证参数
    if [[ -z "$TEST_CLASS" ]]; then
        log_error "请指定测试类名"
        echo ""
        show_help
        exit 1
    fi

    # 查找项目根目录
    PROJECT_ROOT=$(find_project_root "$(pwd)")

    if [[ ! -f "$PROJECT_ROOT/pom.xml" ]]; then
        log_error "未找到 pom.xml，请在 Maven 项目目录下执行此命令"
        exit 1
    fi

    log_info "项目根目录: $PROJECT_ROOT"
    cd "$PROJECT_ROOT"

    # 检测 starter 模块
    local starter_module=$(detect_starter_module "$PROJECT_ROOT")
    local pl_option=""
    
    if [[ -n "$starter_module" ]]; then
        log_info "检测到 starter 模块: ${CYAN}$starter_module${NC}"
        pl_option="-pl $starter_module"
    else
        log_warn "未检测到 starter 模块，将在项目根目录运行"
    fi

    # 构建 argLine（避免本地 dubbo provider 端口冲突并禁用 QoS）
    local argline="-Ddubbo.provider.group=${DUBBO_GROUP} -Ddubbo.protocol.port=-1 -Ddubbo.application.qos.enable=false"

    # 显示配置
    echo ""
    log_info "========== 测试配置 =========="
    log_info "测试类:      ${TEST_CLASS}"
    log_info "Profile:     ${PROFILE}"
    log_info "Dubbo Group: ${DUBBO_GROUP}"
    if [[ -n "$starter_module" ]]; then
        log_info "运行模块:    ${starter_module}"
    fi
    log_info "=============================="
    echo ""

    # 构建 Maven 命令
    local mvn_cmd="mvn -q"
    if [[ -n "$pl_option" ]]; then
        mvn_cmd="$mvn_cmd $pl_option"
    fi
    mvn_cmd="$mvn_cmd test -Dtest=${TEST_CLASS} -Dspring.profiles.active=${PROFILE} -DargLine=\"${argline}\""

    log_step "执行命令:"
    echo "  $mvn_cmd"
    echo ""

    # 执行
    log_step "开始运行测试..."

    set +e
    if [[ -n "$starter_module" ]]; then
        mvn -q -pl "$starter_module" test \
            -Dtest="${TEST_CLASS}" \
            -Dspring.profiles.active="${PROFILE}" \
            -DargLine="${argline}"
    else
        mvn -q test \
            -Dtest="${TEST_CLASS}" \
            -Dspring.profiles.active="${PROFILE}" \
            -DargLine="${argline}"
    fi
    local exit_code=$?
    set -e

    echo ""
    if [[ $exit_code -eq 0 ]]; then
        echo -e "${GREEN}${BOLD}[SUCCESS]${NC} 测试运行完成"
    else
        log_error "测试运行失败，退出码: $exit_code"
        exit $exit_code
    fi
}

main "$@"
