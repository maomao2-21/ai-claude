#!/bin/bash

# Java类注释生成Skill执行脚本
# 使用方法: ./run.sh [目录路径]

set -e

# 脚本目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 默认扫描当前目录
SCAN_DIR="${1:-$(pwd)}"

echo "🚀 启动Java类注释生成Skill..."
echo "📁 扫描目录: $SCAN_DIR"
echo "📍 脚本位置: $SCRIPT_DIR"
echo

# 检查Node.js是否安装
if ! command -v node &> /dev/null; then
    echo "❌ 错误: 未找到Node.js，请先安装Node.js"
    exit 1
fi

# 检查npm是否安装
if ! command -v npm &> /dev/null; then
    echo "❌ 错误: 未找到npm，请先安装npm"
    exit 1
fi

# 进入skill目录
cd "$SCRIPT_DIR"

# 检查package.json是否存在
if [ ! -f "package.json" ]; then
    echo "❌ 错误: 未找到package.json文件"
    exit 1
fi

# 安装依赖（如果需要）
if [ ! -d "node_modules" ]; then
    echo "📦 安装依赖..."
    npm install
    echo "✅ 依赖安装完成"
    echo
fi

# 检查git配置
if ! git config user.name &> /dev/null; then
    echo "⚠️  警告: 未设置git用户名"
    echo "💡 请使用以下命令设置:"
    echo "   git config user.name \"您的姓名\""
    echo "   git config user.email \"您的邮箱\""
    echo
fi

# 显示当前git配置
echo "👤 当前git配置:"
echo "   用户名: $(git config user.name 2>/dev/null || echo '未设置')"
echo "   邮箱: $(git config user.email 2>/dev/null || echo '未设置')"
echo

# 运行skill
echo "🔧 运行Java类注释生成Skill..."
node skill.js

echo
echo "✅ 执行完成！"