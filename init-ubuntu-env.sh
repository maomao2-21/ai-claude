#!/usr/bin/env bash
set -e

# ============================================================
# 重要提示：请勿使用 sudo 运行此脚本！
# 正确的运行方式: ./init-ubuntu-env.sh
# 错误的运行方式: sudo ./init-ubuntu-env.sh
# ============================================================

# 检查是否以 root 用户身份运行
if [ "$EUID" -eq 0 ]; then
    echo "❌ 错误：请勿使用 sudo 或以 root 身份运行此脚本！"
    echo ""
    echo "   当使用 sudo 运行时，用户级别的配置（Oh My Zsh、NVM、SSH Key 等）"
    echo "   会被错误地安装到 /root 目录，而非当前用户的 home 目录。"
    echo ""
    echo "   正确用法："
    echo "     ./init-ubuntu-env.sh"
    echo ""
    echo "   脚本内部会在需要时自动使用 sudo 获取 root 权限。"
    exit 1
fi

# 预先获取 sudo 权限，避免脚本执行中多次输入密码
sudo -v
# 保持 sudo 权限在后台刷新
while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &

ensure_nvm_init_file() {
    local rc_file="$1"

    touch "$rc_file"

    sed -i '/^# >>> NVM 初始化 >>>$/,/^# <<< NVM 初始化 <<<$/d' "$rc_file"

    cat >> "$rc_file" << 'EOF'

# >>> NVM 初始化 >>>
export PATH="$HOME/.local/bin:$PATH"
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
if command -v nvm >/dev/null 2>&1; then
    nvm use --silent default >/dev/null 2>&1 || nvm use --silent --lts >/dev/null 2>&1 || true
fi
hash -r 2>/dev/null || true
# <<< NVM 初始化 <<<
EOF
}

link_current_binary_to_usr_local() {
    local binary_name="$1"
    local binary_path

    binary_path="$(type -P "$binary_name" 2>/dev/null || true)"
    if [ -z "$binary_path" ]; then
        echo "⚠️ 未找到 ${binary_name}，跳过 /usr/local/bin 链接"
        return 0
    fi

    sudo ln -sf "$binary_path" "/usr/local/bin/$binary_name"
}

link_binary_path_to_usr_local() {
    local binary_name="$1"
    local binary_path="$2"

    if [ -z "$binary_path" ] || [ ! -x "$binary_path" ]; then
        echo "⚠️ ${binary_name} 路径无效，跳过 /usr/local/bin 链接: ${binary_path}"
        return 0
    fi

    sudo ln -sf "$binary_path" "/usr/local/bin/$binary_name"
}

echo "📦 当前用户: $USER"
echo "📂 Home 目录: $HOME"
echo ""

echo "===== 配置清华大学镜像源 ====="
# 备份原 sources.list
sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak

# 获取 Ubuntu 版本代号
UBUNTU_CODENAME=$(lsb_release -cs)

# 写入清华镜像源
sudo tee /etc/apt/sources.list > /dev/null <<EOF
deb https://mirrors.tuna.tsinghua.edu.cn/ubuntu/ ${UBUNTU_CODENAME} main restricted universe multiverse
deb https://mirrors.tuna.tsinghua.edu.cn/ubuntu/ ${UBUNTU_CODENAME}-updates main restricted universe multiverse
deb https://mirrors.tuna.tsinghua.edu.cn/ubuntu/ ${UBUNTU_CODENAME}-backports main restricted universe multiverse
deb https://mirrors.tuna.tsinghua.edu.cn/ubuntu/ ${UBUNTU_CODENAME}-security main restricted universe multiverse
EOF

echo "===== 更新系统 ====="
sudo apt update -y

echo "===== 基础工具 ====="
sudo apt install -y \
  build-essential curl wget git vim unzip zip tar \
  ca-certificates gnupg lsb-release software-properties-common \
  apt-transport-https jq tree htop net-tools

echo "===== 安装 Zsh + Oh My Zsh ====="
sudo apt install -y zsh fzf ripgrep bat
sudo chsh -s $(which zsh) $USER

# 安装 Oh My Zsh
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    echo "正在安装 Oh My Zsh..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
    echo "✅ Oh My Zsh 安装成功"
else
    echo "✅ Oh My Zsh 已安装，跳过"
fi

# 安装常用插件
ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

# zsh-autosuggestions（命令自动补全建议）
if [ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]; then
    git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
    echo "✅ 已安装 zsh-autosuggestions 插件"
fi

# zsh-syntax-highlighting（语法高亮）
if [ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]; then
    git clone https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
    echo "✅ 已安装 zsh-syntax-highlighting 插件"
fi

# 配置 .zshrc 启用插件
if [ -f "$HOME/.zshrc" ]; then
    # 替换默认插件配置
    sed -i 's/^plugins=(git)$/plugins=(git zsh-autosuggestions zsh-syntax-highlighting fzf)/' "$HOME/.zshrc"
    echo "✅ 已配置 Oh My Zsh 插件"
fi

# bat 在 Ubuntu 里叫 batcat
mkdir -p ~/.local/bin
ln -sf /usr/bin/batcat ~/.local/bin/bat || true

echo "===== 安装 JDK 8 ====="
# 检测是否已安装 JDK 8
if java -version 2>&1 | grep -q 'version "1.8'; then
    echo "✅ JDK 8 已安装，跳过"
else
    sudo apt install -y openjdk-8-jdk
    sudo update-alternatives --set java /usr/lib/jvm/java-8-openjdk-amd64/jre/bin/java
    sudo update-alternatives --set javac /usr/lib/jvm/java-8-openjdk-amd64/bin/javac
    echo "✅ JDK 8 安装成功"
fi

echo "===== 安装 Maven ====="
# 检测是否已安装兼容的 Maven（手动安装版本）
if command -v mvn &>/dev/null && mvn -v 2>&1 | grep -q "Apache Maven 3"; then
    echo "✅ Maven 已安装，跳过"
else
    # 检测并移除 apt 安装的 Maven（与 JDK 8 不兼容）
    if dpkg -l 2>/dev/null | grep -q "^ii  maven"; then
        echo "检测到 apt 安装的 Maven，正在移除..."
        sudo apt remove -y maven
        sudo apt autoremove -y
    fi

    # 手动安装 Maven（兼容 JDK 8）
    # 注意：清华/阿里云镜像只保留最新版本，旧版本需从 Apache Archive 下载
    MAVEN_VERSION=3.8.8
    MAVEN_HOME=/opt/apache-maven-${MAVEN_VERSION}
    MAVEN_TAR=/tmp/maven.tar.gz

    if [ ! -d "$MAVEN_HOME" ]; then
        echo "正在下载 Maven ${MAVEN_VERSION}..."

        # Apache Archive 永久保留所有版本，优先使用
        if ! wget --timeout=60 -O "$MAVEN_TAR" \
            "https://archive.apache.org/dist/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz"; then
            echo "Apache Archive 下载失败，尝试清华镜像..."
            if ! wget --timeout=30 -O "$MAVEN_TAR" \
                "https://mirrors.tuna.tsinghua.edu.cn/apache/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz"; then
                echo "❌ Maven 下载失败，请手动安装"
                exit 1
            fi
        fi

        # 验证下载是否成功
        if [ ! -s "$MAVEN_TAR" ]; then
            echo "❌ Maven 下载失败，文件为空"
            exit 1
        fi

        sudo tar -xzf "$MAVEN_TAR" -C /opt/
        rm -f "$MAVEN_TAR"

        # 验证解压是否成功
        if [ ! -f "$MAVEN_HOME/bin/mvn" ]; then
            echo "❌ Maven 解压失败"
            exit 1
        fi
    fi

    sudo ln -sf "${MAVEN_HOME}/bin/mvn" /usr/local/bin/mvn

    # 验证安装
    if [ -x /usr/local/bin/mvn ]; then
        echo "✅ Maven ${MAVEN_VERSION} 安装成功"
    else
        echo "❌ Maven 软链接创建失败"
        exit 1
    fi
fi

# 配置 Maven 阿里云镜像仓库
MAVEN_SETTINGS_DIR="$HOME/.m2"
MAVEN_SETTINGS_FILE="$MAVEN_SETTINGS_DIR/settings.xml"
if [ ! -f "$MAVEN_SETTINGS_FILE" ]; then
    echo "正在配置 Maven 阿里云镜像仓库..."
    mkdir -p "$MAVEN_SETTINGS_DIR"
    cat > "$MAVEN_SETTINGS_FILE" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<settings xmlns="http://maven.apache.org/SETTINGS/1.2.0"
          xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
          xsi:schemaLocation="http://maven.apache.org/SETTINGS/1.2.0 https://maven.apache.org/xsd/settings-1.2.0.xsd">
  <mirrors>
    <mirror>
      <id>aliyunmaven</id>
      <mirrorOf>*</mirrorOf>
      <name>阿里云公共仓库</name>
      <url>https://maven.aliyun.com/repository/public</url>
    </mirror>
  </mirrors>
</settings>
EOF
    echo "✅ Maven 阿里云镜像仓库配置完成"
else
    echo "✅ Maven settings.xml 已存在，跳过镜像配置"
fi

echo "===== 安装 Gradle ====="
sudo apt install -y gradle

echo "===== 安装 Node.js (LTS) via NVM ====="
# 安装 NVM（使用 gitee 镜像加速）
if [ ! -d "$HOME/.nvm" ]; then
    echo "正在安装 NVM..."
    git clone https://gitee.com/mirrors/nvm.git "$HOME/.nvm"
    cd "$HOME/.nvm" && git checkout v0.39.7 && cd -
    echo "✅ NVM 安装成功"
fi

# 每次都修正 shell 初始化配置，避免已有 .nvm 但未加载导致命令不可用
ensure_nvm_init_file "$HOME/.bashrc"
ensure_nvm_init_file "$HOME/.zshrc"

export NVM_DIR="$HOME/.nvm"
if [ ! -s "$NVM_DIR/nvm.sh" ]; then
    echo "❌ NVM 安装失败：未找到 $NVM_DIR/nvm.sh"
    exit 1
fi
source "$NVM_DIR/nvm.sh"

# 配置淘宝镜像源加速 Node.js 下载
export NVM_NODEJS_ORG_MIRROR=https://npmmirror.com/mirrors/node

# 统一使用 NVM 的 LTS，避免回落到系统 Node
nvm install --lts
nvm alias default 'lts/*'
nvm use default

NODE_BIN_DIR="$(dirname "$(nvm which current)")"

if ! command -v npm &>/dev/null; then
    echo "❌ npm 不可用，请检查 NVM 配置"
    exit 1
fi

# 配置 npm 淘宝镜像源
npm config set registry https://registry.npmmirror.com

npm install -g pnpm yarn
link_binary_path_to_usr_local node "$NODE_BIN_DIR/node"
link_binary_path_to_usr_local npm "$NODE_BIN_DIR/npm"
link_binary_path_to_usr_local npx "$NODE_BIN_DIR/npx"
link_binary_path_to_usr_local pnpm "$NODE_BIN_DIR/pnpm"
link_binary_path_to_usr_local yarn "$NODE_BIN_DIR/yarn"
echo "✅ Node.js $(node -v) 安装成功（已配置淘宝镜像源）"

echo "===== 数据库客户端工具 ====="
sudo apt install -y mysql-client redis-tools

echo "===== HTTP 调试增强 ====="
sudo apt install -y httpie

echo "===== Java 诊断神器 Arthas ====="
curl -L https://arthas.aliyun.com/arthas-boot.jar -o ~/arthas-boot.jar

echo "===== 安装/更新 Claude Code ====="
# 始终执行安装/更新，确保当前用户环境中有 claude
# npm install -g 会自动处理已安装的情况（更新或跳过）
npm install -g @anthropic-ai/claude-code

CLAUDE_BIN="$NODE_BIN_DIR/claude"
if [ ! -x "$CLAUDE_BIN" ]; then
    echo "❌ Claude Code 安装失败：未找到 $CLAUDE_BIN"
    exit 1
fi

# 清理旧的 native 版本，避免与 npm 全局版本冲突
if [ -x "$HOME/.local/bin/claude" ]; then
    rm -f "$HOME/.local/bin/claude"
fi
hash -r 2>/dev/null || true

"$CLAUDE_BIN" update
link_binary_path_to_usr_local claude "$CLAUDE_BIN"
hash -r 2>/dev/null || true
echo "✅ Claude Code 安装/更新完成"

echo "===== 生成 SSH Key（用于 GitHub/GitLab 集成）====="
SSH_KEY_FILE="$HOME/.ssh/id_rsa"
if [ -f "$SSH_KEY_FILE" ]; then
    echo "✅ SSH Key 已存在，跳过生成"
else
    mkdir -p ~/.ssh
    chmod 700 ~/.ssh
    # 使用 RSA 4096 位（兼容性更好）
    ssh-keygen -t rsa -b 4096 -C "$(whoami)@$(hostname)" -f "$SSH_KEY_FILE" -N ""
    # 启动 ssh-agent 并添加密钥
    eval "$(ssh-agent -s)"
    ssh-add "$SSH_KEY_FILE"
    echo "✅ SSH Key 已生成"
fi

echo ""
echo "===== 安装完成，版本校验 ====="
echo "Java:"
java -version
echo ""
echo "Maven:"
mvn -v 2>/dev/null | head -n 1 || echo "Maven 安装成功（需要新终端生效）"
echo ""
echo "Gradle:"
gradle -v 2>/dev/null | grep "^Gradle" || echo "Gradle 安装成功（需要新终端生效）"
echo ""
echo "Node: $(node -v)"
echo "pnpm: $(pnpm -v)"

echo ""
echo "🎉 Java + 全栈开发环境初始化完成"
echo "⚠️ 请重新打开终端，让环境变量生效"
echo ""
echo "===== SSH 公钥配置 ====="
echo "请将以下公钥添加到阿里云 DevOps: https://account-devops.aliyun.com/settings/ssh"
echo ""
cat ~/.ssh/id_rsa.pub
echo ""
