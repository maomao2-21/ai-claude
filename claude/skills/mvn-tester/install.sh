#!/bin/bash
# ==============================================================================
# mvn-tester 安装脚本
# 自动添加命令别名到 Shell 配置文件
# ==============================================================================

set -e

# 颜色输出
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# 获取 Shell 配置文件路径
get_shell_rc() {
    if [[ -n "$ZSH_VERSION" ]] || [[ "$SHELL" == *"zsh"* ]]; then
        echo "$HOME/.zshrc"
    elif [[ -f "$HOME/.bash_profile" ]]; then
        echo "$HOME/.bash_profile"
    else
        echo "$HOME/.bashrc"
    fi
}

main() {
    echo ""
    log_step "========== mvn-tester 安装工具 =========="
    echo ""

    local shell_rc=$(get_shell_rc)
    log_info "Shell 配置文件: $shell_rc"

    # 检查是否已经安装
    if grep -q "# Maven 测试快捷命令 (mvn-tester)" "$shell_rc" 2>/dev/null; then
        log_warn "别名已存在于 $shell_rc"
        log_info "如需重新安装，请手动删除旧的别名配置后再运行"
        exit 0
    fi

    log_step "添加别名到 $shell_rc..."

    cat >> "$shell_rc" << 'EOF'

# ==============================================================================
# Maven 测试快捷命令 (mvn-tester)
# ==============================================================================

function mtest() {
    bash ~/.claude/skills/mvn-tester/mvn-tester.sh "$@"
}

EOF

    echo ""
    log_info "========== 安装完成 =========="
    echo ""
    log_info "新增命令: mtest <TestClass>"
    echo ""
    log_info "使用示例："
    echo "  mtest OrderServiceTest"
    echo "  mtest -p dev3 OrderServiceIntegrationTest"
    echo "  mtest -g my-group OrderServiceTest"
    echo ""
    log_warn "请执行以下命令使别名生效："
    echo "  source $shell_rc"
    echo ""
}

main "$@"
