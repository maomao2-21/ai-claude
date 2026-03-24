#!/bin/bash

# 飞书文档写入 Skill 包装脚本
# 自动检查和安装依赖，然后运行 skill.js

# 获取脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 检查 node_modules 是否存在
if [ ! -d "$SCRIPT_DIR/node_modules" ]; then
  echo "📦 首次运行，正在安装依赖..."
  cd "$SCRIPT_DIR"
  npm install
  if [ $? -eq 0 ]; then
    echo "✅ 依赖安装完成"
  else
    echo "❌ 依赖安装失败"
    exit 1
  fi
fi

# 运行 skill.js
cd "$SCRIPT_DIR"
node skill.js "$@"
