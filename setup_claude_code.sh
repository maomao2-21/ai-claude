#!/bin/bash

# Claude Code 安装和配置脚本
# 用于安装 Claude Code，并配置相关文件

set -e  # 遇到错误时退出

# 解析参数
SYNC_ONLY=false
USE_SYMLINK=true  # 默认使用软链接模式（仅针对 Commands 和 Agents）

# 获取脚本所在目录的绝对路径
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# 显示帮助信息的函数
show_help() {
    echo "用法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  --sync-only    只同步命令、skills 和配置文件，跳过 tree/Claude Code 的安装"
    echo "  --copy         使用复制模式而不是软链接（针对 Commands 和 Agents）"
    echo "  --help, -h     显示此帮助信息"
    echo ""
    echo "示例:"
    echo "  $0                # 完整安装模式"
    echo "  $0 --sync-only    # 仅同步配置和文件"
    echo "  $0 --copy         # 强制使用复制模式"
    echo "  $0 --help         # 显示帮助信息"
}

for arg in "$@"; do
    case $arg in
        --sync-only)
            SYNC_ONLY=true
            shift
            ;;
        --copy)
            USE_SYMLINK=false
            shift
            ;;
        --help|-h)
            show_help
            exit 0
            ;;
        *)
            echo "❌ 错误: 不支持的参数 '$arg'"
            echo ""
            show_help
            exit 1
            ;;
    esac
done

if [ "$SYNC_ONLY" = true ]; then
    echo "🔄 同步模式：只同步命令、skills 和配置文件..."
else
    echo "🚀 完整安装模式：安装 Claude Code..."
fi

echo "🧹 检查并清理废弃的 Factory/Droid 目录..."
# 清理废弃的 Factory 目录
if [ -d "$HOME/.factory" ]; then
    echo "🗑️  发现废弃的 Factory 目录，正在移除: $HOME/.factory"
    rm -rf "$HOME/.factory"
fi

# 检查 Node.js 和 npm 是否已安装
if ! command -v npm &> /dev/null; then
    echo "❌ 错误: npm 未安装，请先安装 Node.js 和 npm"
    exit 1
fi

# 如果是同步模式，跳过 tree、Claude Code 的安装
if [ "$SYNC_ONLY" = false ]; then

echo "🌳 检查 tree 命令是否已安装..."
# 检查是否已安装 tree 命令
if ! command -v tree &> /dev/null; then
    echo "⚠️  tree 命令未安装，正在尝试安装..."

    # 检测操作系统类型
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS 系统
        if command -v brew &> /dev/null; then
            echo "🍺 使用 Homebrew 安装 tree..."
            brew install tree
            if [ $? -eq 0 ]; then
                echo "✅ tree 安装成功"
            else
                echo "❌ tree 安装失败，请手动安装: brew install tree"
            fi
        else
            echo "🍺 未检测到 Homebrew，正在自动安装..."
            echo "⬇️  下载并安装 Homebrew..."

            # 自动安装 Homebrew
            if /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; then
                echo "✅ Homebrew 安装成功"

                # 添加 Homebrew 到 PATH（针对 Apple Silicon 和 Intel Mac）
                if [[ -d "/opt/homebrew" ]]; then
                    # Apple Silicon Mac
                    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zshrc
                    eval "$(/opt/homebrew/bin/brew shellenv)"
                    echo "✅ 已将 Homebrew 添加到 ~/.zshrc"
                elif [[ -d "/usr/local/bin/brew" ]]; then
                    # Intel Mac
                    echo 'eval "$(/usr/local/bin/brew shellenv)"' >> ~/.zshrc
                    eval "$(/usr/local/bin/brew shellenv)"
                    echo "✅ 已将 Homebrew 添加到 ~/.zshrc"
                fi

                # 安装 tree
                echo "🍺 使用新安装的 Homebrew 安装 tree..."
                if brew install tree; then
                    echo "✅ tree 安装成功"
                else
                    echo "❌ tree 安装失败，请手动安装: brew install tree"
                fi
            else
                echo "❌ Homebrew 自动安装失败，请手动安装"
                echo "   安装 Homebrew: /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
                echo "   安装 tree: brew install tree"
            fi
        fi
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        # Linux 系统
        if command -v apt-get &> /dev/null; then
            echo "📦 使用 apt-get 安装 tree..."
            sudo apt-get update && sudo apt-get install -y tree
        elif command -v yum &> /dev/null; then
            echo "📦 使用 yum 安装 tree..."
            sudo yum install -y tree
        elif command -v dnf &> /dev/null; then
            echo "📦 使用 dnf 安装 tree..."
            sudo dnf install -y tree
        else
            echo "❌ 未检测到支持的包管理器，请手动安装 tree 命令"
            echo "   Ubuntu/Debian: sudo apt-get install tree"
            echo "   CentOS/RHEL: sudo yum install tree"
            echo "   Fedora: sudo dnf install tree"
        fi

        if [ $? -eq 0 ]; then
            echo "✅ tree 安装成功"
        else
            echo "❌ tree 安装失败，请手动安装"
        fi
    else
        echo "⚠️  不支持的操作系统: $OSTYPE，请手动安装 tree 命令"
    fi
else
    echo "✅ tree 命令已安装"
fi

echo "🔍 检查 Claude Code 是否已安装..."
# 检查当前安装的 Claude Code 版本
SKIP_INSTALL=false
if command -v claude &> /dev/null; then
    CURRENT_VERSION=$(claude -version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    if [ -n "$CURRENT_VERSION" ]; then
        MAJOR_MINOR=$(echo "$CURRENT_VERSION" | cut -d. -f1,2)
        if [ "$MAJOR_MINOR" = "2.1" ]; then
            echo "✅ 检测到 Claude Code 版本 $CURRENT_VERSION (2.1.x)，跳过安装"
            SKIP_INSTALL=true
        else
            echo "⚠️  检测到 Claude Code 版本 $CURRENT_VERSION，需要更新到 2.1.x"
        fi
    fi
fi

if [ "$SKIP_INSTALL" = false ]; then
    # 检查是否已安装 Claude Code
    if npm list -g @anthropic-ai/claude-code &> /dev/null; then
        echo "⚠️  检测到已安装的 Claude Code，正在卸载..."

        # 先手动清理残留目录，防止 npm uninstall 失败
        CLAUDE_CODE_DIRS=(
            "/opt/homebrew/lib/node_modules/@anthropic-ai/claude-code"
            "/usr/local/lib/node_modules/@anthropic-ai/claude-code"
            "$HOME/.nvm/versions/node/$(node -v)/lib/node_modules/@anthropic-ai/claude-code"
        )

        for dir in "${CLAUDE_CODE_DIRS[@]}"; do
            if [ -d "$dir" ]; then
                echo "🗑️  清理残留目录: $dir"
                rm -rf "$dir"
            fi
        done

        # 再尝试 npm uninstall（如果目录已清理，这个命令会成功）
        npm uninstall -g @anthropic-ai/claude-code --registry=https://registry.npmmirror.com

        echo "✅ 已卸载并清理旧版本 Claude Code"
    else
        echo "✅ 未检测到已安装的 Claude Code"
    fi

    echo "📦 正在安装 Claude Code..."
    # 安装 Claude Code
    npm install -g @anthropic-ai/claude-code --registry=https://registry.npmmirror.com

    if [ $? -eq 0 ]; then
        echo "✅ Claude Code 安装成功"
    else
        echo "❌ Claude Code 安装失败"
        exit 1
    fi
fi

fi  # 结束 SYNC_ONLY=false 的条件判断

echo "📁 正在配置 Claude Code 命令..."

# 创建 ~/.claude/commands 目录
CLAUDE_COMMANDS_DIR="$HOME/.claude/commands"
mkdir -p "$CLAUDE_COMMANDS_DIR"

# 复制命令文件
if [ -d "claude/commands" ]; then
    echo "🔍 正在扫描 claude/commands 目录..."

    # 先清理 ~/.claude/commands 下的所有软链接、旧目录和旧文件（避免递归链接问题）
    echo "🗑️  清理 ~/.claude/commands 下的软链接和旧文件..."
    for item in "$CLAUDE_COMMANDS_DIR"/*; do
        if [ -L "$item" ]; then
            echo "   移除软链接: $(basename "$item")"
            rm "$item"
        elif [ -d "$item" ]; then
            echo "   移除旧目录: $(basename "$item")"
            rm -rf "$item"
        elif [ -f "$item" ]; then
            echo "   移除旧文件: $(basename "$item")"
            rm "$item"
        fi
    done

    # 遍历 claude/commands 下的所有子目录
    for subdir in claude/commands/*; do
        if [ -d "$subdir" ]; then
            subdir_name=$(basename "$subdir")
            echo "📂 处理子目录: $subdir_name"

            # 1. 配置 ~/.claude/commands (支持软链接)
            claude_subdir="$CLAUDE_COMMANDS_DIR/$subdir_name"
            if [ "$USE_SYMLINK" = true ]; then
                # 使用软链接：直接链接整个子目录
                source_abs_path="$SCRIPT_DIR/$subdir"
                ln -sf "$source_abs_path" "$claude_subdir"
                echo "   🔗 已链接目录: $subdir_name → ~/.claude/commands/$subdir_name (Claude)"
            else
                # 使用复制：逐个文件复制
                mkdir -p "$claude_subdir"
                for file in "$subdir"/*; do
                    if [ -f "$file" ]; then
                        filename=$(basename "$file")
                        # 如果是.sh文件，则过滤
                        if [ "$filename" == "*.sh" ]; then
                            echo "   ⚠️ 警告: $filename 是.sh文件，跳过处理"
                            continue
                        fi
                        cp "$file" "$claude_subdir/$filename"
                        echo "   ✅ 已复制: $filename → $subdir_name/$filename (Claude)"
                    fi
                done
            fi

        fi
    done

    # 处理 claude/commands 下的顶层文件
    for file in claude/commands/*; do
        if [ -f "$file" ]; then
            filename=$(basename "$file")
            if [ "$USE_SYMLINK" = true ]; then
                source_abs_path="$SCRIPT_DIR/$file"
                ln -sf "$source_abs_path" "$CLAUDE_COMMANDS_DIR/$filename"
                echo "   🔗 已链接文件: $filename → ~/.claude/commands/$filename"
            else
                cp "$file" "$CLAUDE_COMMANDS_DIR/$filename"
                echo "   ✅ 已复制: $filename → ~/.claude/commands/$filename"
            fi
        fi
    done

    echo "✅ 所有命令文件配置完成"
else
    echo "⚠️  警告: claude/commands 目录不存在，跳过命令配置"
fi

echo "📁 正在配置 Claude Code Agents..."
# 复制 agents 目录到用户 Claude 目录
if [ -d "claude/agents" ]; then
    echo "🔍 正在配置 claude/agents 目录到 ~/.claude/agents..."
    mkdir -p "$HOME/.claude/agents"

    # 先清理目标目录下的所有软链接和旧文件（避免递归链接问题）
    echo "🗑️  清理 ~/.claude/agents 下的软链接和旧文件..."
    for item in "$HOME/.claude/agents"/*; do
        if [ -L "$item" ] || [ -f "$item" ]; then
            echo "   移除: $(basename "$item")"
            rm "$item"
        fi
    done

    if [ "$USE_SYMLINK" = true ]; then
        # 使用软链接
        # 遍历 agents 下的所有文件进行链接
        for agent_file in claude/agents/*; do
            if [ -e "$agent_file" ]; then
                filename=$(basename "$agent_file")
                source_abs_path="$SCRIPT_DIR/$agent_file"
                target_file="$HOME/.claude/agents/$filename"
                ln -sf "$source_abs_path" "$target_file"
                echo "   🔗 已链接 Agent: $filename"
            fi
        done
        echo "✅ 已链接 agents 到 ~/.claude/agents"
    else
        # 复制所有 agent 文件
        cp -r claude/agents/* "$HOME/.claude/agents/"
        echo "✅ 已复制 agents 目录到 ~/.claude/agents"
    fi
else
    echo "⚠️  警告: claude/agents 目录不存在，跳过配置"
fi

echo "📁 正在配置 Claude Code Skills..."
# 复制技能目录到用户 Claude 目录
if [ -d "claude/skills" ]; then
    echo "🔍 正在复制 claude/skills 目录到 ~/.claude/skills..."
    mkdir -p "$HOME/.claude/skills"

    # 使用 tar 管道复制并排除 node_modules
    (cd claude/skills && tar --exclude='node_modules' -cf - .) | (cd "$HOME/.claude/skills" && tar -xf -)

    echo "✅ 已复制技能目录到 ~/.claude/skills"

    # 设置技能目录权限
    find "$HOME/.claude/skills" -type f -name "*.sh" -exec chmod +x {} \;
    find "$HOME/.claude/skills" -type f -name "run.sh" -exec chmod +x {} \;
    echo "✅ 已设置技能目录权限"

    # 检查并安装依赖
    echo "📦 检查并安装 Skills 依赖..."

    # 首先安装父目录的依赖（公共依赖，如 feishu-token-manager.js 需要的 axios）
    if [ -f "$HOME/.claude/skills/package.json" ]; then
        echo "   📥 正在安装父目录公共依赖..."
        rm -rf "$HOME/.claude/skills/node_modules"
        (cd "$HOME/.claude/skills" && npm install --production --registry=https://registry.npmmirror.com)
        if [ $? -eq 0 ]; then
            echo "   ✅ 父目录公共依赖安装成功"
        else
            echo "   ❌ 父目录公共依赖安装失败"
        fi
    fi

    # 然后安装各个子skill的依赖
    for skill_dir in "$HOME/.claude/skills"/*; do
        if [ -d "$skill_dir" ] && [ -f "$skill_dir/package.json" ]; then
            skill_name=$(basename "$skill_dir")
            echo "   📥 正在为 $skill_name 安装依赖..."
            # 删除旧的 node_modules，避免状态污染
            rm -rf "$skill_dir/node_modules"
            (cd "$skill_dir" && npm install --production --registry=https://registry.npmmirror.com)
            if [ $? -eq 0 ]; then
                echo "   ✅ $skill_name 依赖安装成功"
            else
                echo "   ❌ $skill_name 依赖安装失败"
            fi
        fi
    done

else
    echo "⚠️  警告: claude/skills 目录不存在，跳过复制"
fi

echo "📁 正在配置 Java 项目 Skills 模板..."
# 复制 Java 项目 Skills 模板到用户目录
JAVA_SKILLS_SOURCE="claude/java-project-skills"
JAVA_SKILLS_TARGET="$HOME/.claude/java-project-skills"

if [ -d "$JAVA_SKILLS_SOURCE" ]; then
    # 创建目标目录
    mkdir -p "$HOME/.claude"
    
    # 如果目标目录已存在，先删除旧版本
    if [ -d "$JAVA_SKILLS_TARGET" ]; then
        echo "🗑️  删除旧版本 Java Skills 模板..."
        rm -rf "$JAVA_SKILLS_TARGET"
    fi
    
    # 复制 skills 模板
    cp -r "$JAVA_SKILLS_SOURCE" "$JAVA_SKILLS_TARGET"
    echo "✅ Java 项目 Skills 模板已复制到: $JAVA_SKILLS_TARGET"
else
    echo "⚠️  警告: Java Skills 模板目录不存在: $JAVA_SKILLS_SOURCE，跳过复制"
fi

echo "📁 正在配置 Opencode 兼容性..."
OPENCODE_CONFIG_DIR="$HOME/.config/opencode"
mkdir -p "$OPENCODE_CONFIG_DIR"

# 配置 command 软链接
# 注意：必须先移除旧的软链接或目录，否则 ln -s 会失败或在目标目录内创建递归链接
if [ -L "$OPENCODE_CONFIG_DIR/command" ] || [ -d "$OPENCODE_CONFIG_DIR/command" ]; then
    rm -rf "$OPENCODE_CONFIG_DIR/command"
fi
if [ -d "$HOME/.claude/commands" ]; then
    ln -s "$HOME/.claude/commands" "$OPENCODE_CONFIG_DIR/command"
    echo "✅ 已链接: ~/.claude/commands → ~/.config/opencode/command"
fi

# 配置 agent 软链接
if [ -L "$OPENCODE_CONFIG_DIR/agent" ] || [ -d "$OPENCODE_CONFIG_DIR/agent" ]; then
    rm -rf "$OPENCODE_CONFIG_DIR/agent"
fi
if [ -d "$HOME/.claude/agents" ]; then
    ln -s "$HOME/.claude/agents" "$OPENCODE_CONFIG_DIR/agent"
    echo "✅ 已链接: ~/.claude/agents → ~/.config/opencode/agent"
fi

# 配置 skill 软链接
if [ -L "$OPENCODE_CONFIG_DIR/skill" ] || [ -d "$OPENCODE_CONFIG_DIR/skill" ]; then
    rm -rf "$OPENCODE_CONFIG_DIR/skill"
fi
if [ -d "$HOME/.claude/skills" ]; then
    ln -s "$HOME/.claude/skills" "$OPENCODE_CONFIG_DIR/skill"
    echo "✅ 已链接: ~/.claude/skills → ~/.config/opencode/skill"
fi

echo "📁 正在配置 Codex Commands 兼容性..."
CODEX_PROMPTS_DIR="$HOME/.codex/prompts"
CODEX_XM_SOURCE_DIR="$SCRIPT_DIR/claude/commands/xm"
mkdir -p "$CODEX_PROMPTS_DIR"

if [ -d "$CODEX_XM_SOURCE_DIR" ]; then
    echo "🔍 正在配置 xm commands 到 ~/.codex/prompts..."
    for cmd_file in "$CODEX_XM_SOURCE_DIR"/*; do
        if [ -f "$cmd_file" ]; then
            filename=$(basename "$cmd_file")
            target_file="$CODEX_PROMPTS_DIR/$filename"

            # 先移除旧软链接（如有），再重新创建
            if [ -L "$target_file" ]; then
                rm "$target_file"
            fi

            ln -s "$cmd_file" "$target_file"
            echo "   🔗 已链接 Codex Command: $filename"
        fi
    done
    echo "✅ 已链接 xm commands 到 ~/.codex/prompts"
else
    echo "⚠️  警告: xm commands 目录不存在: $CODEX_XM_SOURCE_DIR，跳过 Codex prompts 配置"
fi

echo "📁 正在配置 Codex 兼容性..."
CODEX_AGENTS_DIR="$HOME/.agents"
mkdir -p "$CODEX_AGENTS_DIR"

# 配置 Codex skills 软链接
if [ -L "$CODEX_AGENTS_DIR/skills" ] || [ -d "$CODEX_AGENTS_DIR/skills" ]; then
    rm -rf "$CODEX_AGENTS_DIR/skills"
fi
if [ -d "$HOME/.claude/skills" ]; then
    ln -s "$HOME/.claude/skills" "$CODEX_AGENTS_DIR/skills"
    echo "✅ 已链接: ~/.claude/skills → ~/.agents/skills"
fi

# 配置 Codex agents 软链接
if [ -L "$CODEX_AGENTS_DIR/agents" ] || [ -d "$CODEX_AGENTS_DIR/agents" ]; then
    rm -rf "$CODEX_AGENTS_DIR/agents"
fi
if [ -d "$HOME/.claude/agents" ]; then
    ln -s "$HOME/.claude/agents" "$CODEX_AGENTS_DIR/agents"
    echo "✅ 已链接: ~/.claude/agents → ~/.agents/agents"
fi

echo "📁 正在配置 Claude Code Plugins..."
# 配置本地 Plugin Marketplace
PLUGINS_SOURCE="$SCRIPT_DIR/claude/plugins"
PLUGINS_MARKETPLACE_FILE="$PLUGINS_SOURCE/.claude-plugin/marketplace.json"

if [ -f "$PLUGINS_MARKETPLACE_FILE" ]; then
    echo "🔍 检测到本地 Plugin Marketplace: $PLUGINS_SOURCE"

    # 检查 jq 依赖（memory plugin 需要）
    if ! command -v jq &> /dev/null; then
        echo "⚠️  警告: jq 未安装，Memory Plugin 需要 jq 来解析 JSON"
        echo "   macOS: brew install jq"
        echo "   Ubuntu: sudo apt-get install jq"
    else
        echo "✅ jq 已安装"
    fi

    # 检查 claude 命令是否可用
    if command -v claude &> /dev/null; then
        echo "🔌 正在添加本地 Plugin Marketplace..."

        # 添加 marketplace（如果已存在会自动更新）
        if claude plugin marketplace add "$PLUGINS_SOURCE" 2>&1 | grep -q "Successfully"; then
            echo "✅ Marketplace 添加成功: xm-marketplace"
        else
            echo "⚠️  Marketplace 可能已存在，尝试更新..."
            claude plugin marketplace update xm-marketplace 2>/dev/null || true
        fi

        echo "🔌 正在安装 Memory Plugin..."
        # 先卸载确保能够重新安装最新代码
        claude plugin uninstall memory@xm-marketplace 2>/dev/null || true
        if claude plugin install memory@xm-marketplace 2>&1 | grep -q "Successfully"; then
            echo "✅ Memory Plugin 安装成功"
        else
            echo "❌ Memory Plugin 安装失败，请尝试手动运行安装命令"
        fi

        echo ""
        echo "💡 Plugin 使用方式："
        echo "   /memory:memory-search \"关键词\"  - 搜索项目记忆和 git 历史"
        echo ""
    else
        echo "⚠️  claude 命令不可用，跳过自动安装 Plugin"
        echo ""
        echo "💡 请手动安装 Plugin："
        echo "   claude plugin marketplace add $PLUGINS_SOURCE"
        echo "   claude plugin install memory@xm-marketplace"
        echo ""
    fi
else
    echo "⚠️  警告: 本地 Plugin Marketplace 不存在，跳过 plugin 配置"
fi

echo ""
if [ "$SYNC_ONLY" = true ]; then
    echo "🎉 Claude Code 命令和技能同步完成！"
    echo ""
    echo "   • 命令文件 (位于 ~/.claude/commands/)"
    if [ "$USE_SYMLINK" = true ]; then
        echo "     (软链接模式: 指向仓库源文件)"
    fi
    echo "   • Agents 文件 (位于 ~/.claude/agents/)"
    if [ "$USE_SYMLINK" = true ]; then
        echo "     (软链接模式: 指向仓库源文件)"
    fi
    echo "   • 技能文件 (位于 ~/.claude/skills/)"
    echo "   • Java 项目 Skills 模板 (位于 ~/.claude/java-project-skills/)"
    echo "   • Opencode command 文件 (位于 ~/.config/opencode/command/)"
    echo "   • Opencode agent 文件 (位于 ~/.config/opencode/agent/)"
    echo "   • Codex commands 文件 (位于 ~/.codex/prompts/)"
    echo "   • Codex skills 文件 (位于 ~/.agents/skills/)"
    echo "   • Codex agents 文件 (位于 ~/.agents/agents/)"
    echo ""
    echo "💡 提示："
    echo "   • Commands 和 Agents 已配置为软链接，仓库更新后会自动生效"
    echo "   • Skills 和 Opencode/Codex 配置为复制模式，如需更新请再次运行此脚本"
    echo "   • Memory Plugin 已自动安装，使用 /memory:memory-search 搜索项目记忆"
else
    echo "🎉 Claude Code 安装配置完成！"
    echo ""
    echo "📋 安装的组件："
    echo "   • tree 命令 (系统工具)"
    echo "   • Claude Code (全局安装)"
    echo "   • 命令文件 (保持子目录结构，位于 ~/.claude/commands/)"
    if [ "$USE_SYMLINK" = true ]; then
        echo "     (软链接模式: 指向仓库源文件)"
    fi
    echo "   • Agents 文件 (位于 ~/.claude/agents/)"
    if [ "$USE_SYMLINK" = true ]; then
        echo "     (软链接模式: 指向仓库源文件)"
    fi
    echo "   • 技能文件 (位于 ~/.claude/skills/)"
    echo "   • Java 项目 Skills 模板 (位于 ~/.claude/java-project-skills/)"
    echo "   • Opencode command 文件 (位于 ~/.config/opencode/command/)"
    echo "   • Opencode agent 文件 (位于 ~/.config/opencode/agent/)"
    echo "   • Codex commands 文件 (位于 ~/.codex/prompts/)"
    echo "   • Codex skills 文件 (位于 ~/.agents/skills/)"
    echo "   • Codex agents 文件 (位于 ~/.agents/agents/)"
    echo ""
    echo "🔧 使用方法："
    echo "   • 运行 'claude' 启动 Claude Code"
    echo ""
    echo "💡 提示："
    echo "   • Commands 和 Agents 已配置为软链接，仓库更新后会自动生效"
    echo "   • Skills 和 Opencode/Codex 配置为复制模式，如需更新请再次运行此脚本"
    echo "   • 如需添加更多命令，请在 ~/.claude/commands 目录下添加"
    echo "   • Memory Plugin 已自动安装，使用 /memory:memory-search 搜索项目记忆"
    echo ""
fi
