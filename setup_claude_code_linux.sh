#!/bin/bash

# Claude Code 安装和配置脚本 (Linux 专用版)
# 用于在 Linux 环境下安装 Claude Code 并配置命令和技能

set -e  # 遇到错误时退出

echo "🚀 开始配置 Claude Code (Linux 环境)..."

echo "🧹 检查并清理废弃的 Factory/Droid 目录..."
# 清理废弃的 Factory 目录
if [ -d "$HOME/.factory" ]; then
    echo "🗑️  发现废弃的 Factory 目录，正在移除: $HOME/.factory"
    rm -rf "$HOME/.factory"
fi

# 检查 Node.js 和 npm 是否已安装
if ! command -v npm &> /dev/null; then
    echo "❌ 错误: npm 未安装，正在尝试安装 Node.js 和 npm..."

    # 检测包管理器并尝试安装
    if command -v apt-get &> /dev/null; then
        echo "   📥 检测到 apt-get，使用 sudo apt-get install nodejs npm 安装..."
        sudo apt-get update && sudo apt-get install -y nodejs npm
    elif command -v yum &> /dev/null; then
        echo "   📥 检测到 yum，使用 sudo yum install nodejs npm 安装..."
        sudo yum install -y nodejs npm
    elif command -v dnf &> /dev/null; then
        echo "   📥 检测到 dnf，使用 sudo dnf install nodejs npm 安装..."
        sudo dnf install -y nodejs npm
    else
        echo "❌ 无法检测到支持的包管理器 (apt-get/yum/dnf)"
        echo "   请手动安装 Node.js 和 npm 后重试："
        echo "   Ubuntu/Debian: sudo apt-get install nodejs npm"
        echo "   CentOS/RHEL: sudo yum install nodejs npm"
        echo "   Fedora: sudo dnf install nodejs npm"
        echo "   或访问: https://nodejs.org/"
        exit 1
    fi

    # 验证安装是否成功
    if ! command -v npm &> /dev/null; then
        echo "❌ npm 安装失败，请手动安装后重试"
        exit 1
    fi
fi

echo "✅ 检测到 npm 已安装 (版本: $(npm --version))"

# 检查并安装 Claude Code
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
    if npm list -g @anthropic-ai/claude-code &> /dev/null; then
        echo "✅ Claude Code 已安装，但版本不是 2.1.x，正在更新..."
        npm install -g @anthropic-ai/claude-code --registry=https://registry.npmmirror.com
        if [ $? -eq 0 ]; then
            echo "✅ Claude Code 更新成功"
        else
            echo "❌ Claude Code 更新失败"
            exit 1
        fi
    else
        echo "📥 Claude Code 未安装，正在安装..."
        npm install -g @anthropic-ai/claude-code --registry=https://registry.npmmirror.com
        if [ $? -eq 0 ]; then
            echo "✅ Claude Code 安装成功"
        else
            echo "❌ Claude Code 安装失败"
            exit 1
        fi
    fi
fi

echo "📁 正在配置 Claude Code 命令..."

# 创建 ~/.claude/commands 目录
CLAUDE_COMMANDS_DIR="$HOME/.claude/commands"
mkdir -p "$CLAUDE_COMMANDS_DIR"

# 复制 code-generator.jar 到 xm 命令目录
XM_COMMANDS_DIR="$CLAUDE_COMMANDS_DIR/xm"
mkdir -p "$XM_COMMANDS_DIR"

# 复制命令文件
if [ -d "claude/commands" ]; then
    echo "🔍 正在扫描 claude/commands 目录..."

    # 遍历 claude/commands 下的所有子目录
    for subdir in claude/commands/*; do
        if [ -d "$subdir" ]; then
            subdir_name=$(basename "$subdir")
            echo "📂 处理子目录: $subdir_name"

            # 保持原始子目录结构
            claude_subdir="$CLAUDE_COMMANDS_DIR/$subdir_name"
            mkdir -p "$claude_subdir"

            # 遍历子目录中的所有文件
            for file in "$subdir"/*; do
                if [ -f "$file" ]; then
                    filename=$(basename "$file")
                    echo "   📄 处理文件: $filename"
                    # 如果是.sh文件，则过滤
                    if [[ "$filename" == *.sh ]]; then
                        echo "   ⚠️ 警告: $filename 是.sh文件，跳过复制"
                        continue
                    fi

                    # 复制到 ~/.claude/commands 保持子目录结构
                    cp "$file" "$claude_subdir/$filename"
                    echo "   ✅ 已复制: $filename → $subdir_name/$filename"
                fi
            done
        fi
    done

    # 处理 claude/commands 下的顶层文件
    for file in claude/commands/*; do
        if [ -f "$file" ]; then
            filename=$(basename "$file")
            cp "$file" "$CLAUDE_COMMANDS_DIR/$filename"
            echo "   ✅ 已复制: $filename → ~/.claude/commands/$filename"
        fi
    done

    echo "✅ 所有命令文件已复制完成"
else
    echo "⚠️  警告: claude/commands 目录不存在，跳过命令复制"
fi

# 复制 settings.json 到 ~/.claude/settings.json
if [ -f "claude/settings.json" ]; then
    mv "$HOME/.claude/settings.json" "$HOME/.claude/settings.json.xm_bak" 2>/dev/null || true
    cp "claude/settings.json" "$HOME/.claude/settings.json"
    echo "✅ 已复制配置文件到 $HOME/.claude/settings.json"
else
    echo "⚠️  警告: claude/settings.json 文件不存在，跳过复制"
fi

echo "📁 正在配置 Claude Code Agents..."
# 复制 agents 目录到用户 Claude 目录
if [ -d "claude/agents" ]; then
    echo "🔍 正在复制 claude/agents 目录到 ~/.claude/agents..."
    mkdir -p "$HOME/.claude/agents"

    # 复制所有 agent 文件
    cp -r claude/agents/* "$HOME/.claude/agents/"

    echo "✅ 已复制 agents 目录到 ~/.claude/agents"
else
    echo "⚠️  警告: claude/agents 目录不存在，跳过复制"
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

echo ""
echo "🎉 Claude Code 配置完成！"
echo ""
echo "📋 已配置的内容："
echo "   • 命令文件 (保持子目录结构，位于 ~/.claude/commands/)"
echo "   • Agents 文件 (位于 ~/.claude/agents/)"
echo "   • 技能文件 (位于 ~/.claude/skills/)"
echo ""
echo "🔧 使用方法："
echo "   • 运行 'claude' 启动 Claude Code"
echo ""
