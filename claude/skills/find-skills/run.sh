#!/bin/bash
# find-skills - 技能发现和安装工具
# 功能：根据关键词搜索社区 Skill，安装时自动判断路径：
#   - 若在包含 setup_claude_code.sh 的工程内，则下载到工程 claude/skills/ 并 sync
#   - 否则直接全局安装到用户目录
#
# 跨平台兼容：macOS / Linux / WSL2（Windows 用户请在 WSL2 下运行）
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ==================== 颜色定义 ====================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# ==================== 帮助信息 ====================
show_usage() {
    echo -e "${BLUE}用法:${NC}"
    echo "  bash $0 \"<搜索关键词>\"               # 搜索匹配的 Skill"
    echo "  bash $0 --install <owner/repo@skill>   # 安装指定 Skill"
    echo "  bash $0 --list                          # 列出已安装的 Skills"
    echo ""
    echo -e "${BLUE}示例:${NC}"
    echo "  bash $0 \"react performance\""
    echo "  bash $0 \"code review pr\""
    echo "  bash $0 --install vercel-labs/agent-skills@vercel-react-best-practices"
    exit 1
}

# ==================== 工程根目录查找 ====================
# 从当前 pwd 向上查找含有 setup_claude_code.sh 的目录（兼容 WSL 挂载路径）
find_project_root() {
    local dir
    dir="$(pwd)"
    while true; do
        if [ -f "$dir/setup_claude_code.sh" ]; then
            echo "$dir"
            return 0
        fi
        local parent
        parent="$(dirname "$dir")"
        # 到达根目录（/ 或 WSL 的 /mnt/c 等）时停止
        if [ "$parent" = "$dir" ]; then
            break
        fi
        dir="$parent"
    done
    return 1
}

# ==================== 检查 skills CLI ====================
check_skills_cli() {
    # 先判断 skills CLI 是否已在本地缓存，未缓存时提前告知用户会有等待
    if ! npx skills --version &>/dev/null 2>&1; then
        echo -e "${YELLOW}📦 首次运行需要下载 skills CLI，请稍候...${NC}" >&2
        npx --yes skills --version &>/dev/null 2>&1 || true
    fi
}

# ==================== 安装 Skill 到工程并 sync ====================
install_to_project() {
    local PACKAGE="$1"
    local SKILL_DIR_NAME="$2"
    local PROJECT_ROOT="$3"
    local TARGET_SKILL_DIR="$PROJECT_ROOT/claude/skills/$SKILL_DIR_NAME"

    echo -e "${BLUE}📍 检测到工程目录：${PROJECT_ROOT}${NC}" >&2
    echo -e "${BLUE}📥 正在下载 Skill：${PACKAGE}${NC}" >&2

    # 用临时目录承接 npx skills add 的安装结果
    local TMP_DIR
    TMP_DIR=$(mktemp -d)
    # shellcheck disable=SC2064
    trap "rm -rf $TMP_DIR" EXIT

    # 在临时目录执行安装，npx skills add 默认安装到 <cwd>/.claude/skills/<name>/
    (cd "$TMP_DIR" && npx skills add "$PACKAGE" -y 2>&1) || {
        echo -e "${RED}❌ 下载失败，请检查包名是否正确${NC}" >&2
        echo "  可在 https://skills.sh 查找正确包名" >&2
        exit 1
    }

    # 定位下载结果（skills CLI 可能安装到临时目录或用户目录）
    local DOWNLOADED_DIR=""
    for candidate in \
        "$TMP_DIR/.claude/skills/$SKILL_DIR_NAME" \
        "$TMP_DIR/skills/$SKILL_DIR_NAME" \
        "$HOME/.claude/skills/$SKILL_DIR_NAME"; do
        if [ -d "$candidate" ] && [ -f "$candidate/SKILL.md" ]; then
            DOWNLOADED_DIR="$candidate"
            break
        fi
    done

    if [ -z "$DOWNLOADED_DIR" ]; then
        echo -e "${RED}❌ 无法定位下载的 Skill 文件，请手动处理${NC}" >&2
        echo "  请将 Skill 文件放入：$TARGET_SKILL_DIR/" >&2
        echo "  再执行：cd $PROJECT_ROOT && bash setup_claude_code.sh --sync-only" >&2
        exit 1
    fi

    # 写入工程目录（覆盖已有同名 Skill）
    if [ -d "$TARGET_SKILL_DIR" ]; then
        echo -e "${YELLOW}⚠️  已存在同名 Skill，将覆盖：${TARGET_SKILL_DIR}${NC}" >&2
        rm -rf "$TARGET_SKILL_DIR"
    fi
    mkdir -p "$TARGET_SKILL_DIR"
    # 使用 LC_ALL=C 避免 WSL 下文件名乱码问题
    LC_ALL=C cp -r "$DOWNLOADED_DIR"/. "$TARGET_SKILL_DIR/"

    # 确保脚本有执行权限（WSL 下可能丢失）
    find "$TARGET_SKILL_DIR" -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true

    echo -e "${GREEN}✅ 已写入工程目录：${TARGET_SKILL_DIR}${NC}" >&2

    # 执行同步
    echo "" >&2
    echo -e "${BLUE}🔄 正在同步（setup_claude_code.sh --sync-only）...${NC}" >&2
    cd "$PROJECT_ROOT"
    if bash setup_claude_code.sh --sync-only; then
        echo ""
        echo -e "${GREEN}🎉 安装完成！${NC}"
        echo ""
        echo -e "  Skill：  ${CYAN}${SKILL_DIR_NAME}${NC}"
        echo -e "  工程：   ${TARGET_SKILL_DIR}"
        echo -e "  用户：   ${HOME}/.claude/skills/${SKILL_DIR_NAME}"
        echo ""
        echo "重新开始 Claude Code 会话后即可使用新技能 ✨"
    else
        echo -e "${RED}❌ 同步失败，请手动执行：${NC}" >&2
        echo "  cd $PROJECT_ROOT && bash setup_claude_code.sh --sync-only" >&2
        exit 1
    fi
}

# ==================== 全局安装 Skill ====================
install_global() {
    local PACKAGE="$1"
    local SKILL_DIR_NAME="$2"

    echo -e "${YELLOW}ℹ️  当前目录不在本工程内，将直接全局安装到用户目录${NC}" >&2
    echo -e "${BLUE}📥 正在安装 Skill：${PACKAGE}${NC}" >&2

    if npx skills add "$PACKAGE" -g -y; then
        # 确保权限（在 WSL 下极为关键）
        local GLOBAL_SKILL_DIR="$HOME/.claude/skills/$SKILL_DIR_NAME"
        if [ -d "$GLOBAL_SKILL_DIR" ]; then
            find "$GLOBAL_SKILL_DIR" -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
        fi
        echo ""
        echo -e "${GREEN}🎉 安装完成！${NC}"
        echo ""
        echo -e "  Skill：  ${CYAN}${SKILL_DIR_NAME}${NC}"
        echo -e "  用户：   ${HOME}/.claude/skills/${SKILL_DIR_NAME}"
        echo ""
        echo "重新开始 Claude Code 会话后即可使用新技能 ✨"
    else
        echo -e "${RED}❌ 安装失败，请检查包名是否正确${NC}" >&2
        echo "  可在 https://skills.sh 查找正确包名" >&2
        exit 1
    fi
}

# ==================== 参数检查 ====================
if [ $# -lt 1 ]; then
    show_usage
fi

# ==================== 环境检测 ====================
if ! command -v node &>/dev/null; then
    echo -e "${RED}❌ 错误：未找到 Node.js，请先安装 Node.js（>= 18）${NC}" >&2
    echo "  下载地址：https://nodejs.org/" >&2
    # WSL 用户额外提示
    if grep -qi microsoft /proc/version 2>/dev/null; then
        echo "  WSL 环境建议：在 WSL 内通过 nvm 安装 Node.js" >&2
        echo "    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash" >&2
        echo "    nvm install --lts" >&2
    fi
    exit 1
fi

# ==================== 主逻辑 ====================
MODE="$1"

case "$MODE" in

    --list)
        SKILLS_DIR="$HOME/.claude/skills"
        if [ ! -d "$SKILLS_DIR" ]; then
            echo -e "${YELLOW}⚠️  ~/.claude/skills 目录不存在${NC}"
            exit 0
        fi
        echo -e "${BLUE}📋 已安装的 Skills（~/.claude/skills/）：${NC}"
        echo ""
        for skill_dir in "$SKILLS_DIR"/*/; do
            if [ -d "$skill_dir" ]; then
                skill_name=$(basename "$skill_dir")
                # tr -d '\r' 处理 Windows 行尾（CRLF）问题
                skill_desc=$(grep -m1 '^description:' "$skill_dir/SKILL.md" 2>/dev/null \
                    | sed 's/^description: *//' | tr -d '"' | tr -d '\r' || true)
                if [ -n "$skill_desc" ]; then
                    echo -e "  ${CYAN}•${NC} ${GREEN}${skill_name}${NC} - ${skill_desc}"
                else
                    echo -e "  ${CYAN}•${NC} ${GREEN}${skill_name}${NC}"
                fi
            fi
        done
        echo ""
        ;;

    --install)
        if [ -z "$2" ]; then
            echo -e "${RED}❌ 错误：请指定要安装的 Skill 包名${NC}" >&2
            echo "  示例：bash $0 --install vercel-labs/agent-skills@vercel-react-best-practices" >&2
            exit 1
        fi
        PACKAGE="$2"

        # 提取 Skill 本地目录名（取 @ 后面部分，或最后一段路径）
        if [[ "$PACKAGE" == *"@"* ]]; then
            SKILL_DIR_NAME="${PACKAGE##*@}"
        else
            SKILL_DIR_NAME="${PACKAGE##*/}"
        fi

        check_skills_cli

        # 判断是否在工程目录内
        PROJECT_ROOT=$(find_project_root 2>/dev/null || true)

        if [ -n "$PROJECT_ROOT" ]; then
            install_to_project "$PACKAGE" "$SKILL_DIR_NAME" "$PROJECT_ROOT"
        else
            install_global "$PACKAGE" "$SKILL_DIR_NAME"
        fi
        ;;

    --*)
        echo -e "${RED}❌ 未知参数：$MODE${NC}" >&2
        show_usage
        ;;

    *)
        # ===== 搜索模式 =====
        QUERY="$*"
        echo -e "${BLUE}🔍 正在搜索 Skill：\"${QUERY}\"${NC}" >&2
        echo "" >&2
        check_skills_cli

        SEARCH_RESULT=$(npx skills find "$QUERY" 2>/dev/null || true)

        if [ -z "$SEARCH_RESULT" ] || echo "$SEARCH_RESULT" | grep -qi "no results\|not found\|0 results"; then
            echo -e "${YELLOW}⚠️  未找到与 \"${QUERY}\" 相关的 Skill${NC}"
            echo ""
            echo "💡 建议："
            echo "  1. 尝试使用英文关键词（如 \"code review\" 而非 \"代码审查\"）"
            echo "  2. 使用更简化的关键词"
            echo "  3. 在 https://skills.sh 上手动浏览所有可用 Skills"
            echo ""
            echo "  如果没有现成的 Skill，可参考《Claude-Code-Skills-开发指南.md》自己开发一个！"
        else
            echo "$SEARCH_RESULT"
            echo ""
            echo -e "${GREEN}✨ 找到匹配结果！${NC}"
            echo ""
            echo "安装命令（在本工程目录下运行会自动 sync；其他目录则全局安装）："
            echo -e "  ${BLUE}bash $0 --install <owner/repo@skill-name>${NC}"
            echo ""
            echo -e "更多 Skills：${BLUE}https://skills.sh${NC}"
        fi
        ;;
esac
