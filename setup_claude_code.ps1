# Claude Code Windows 安装脚本
# 自动安装 WSL2 + Ubuntu，用户在 WSL2 中使用 Claude Code
#
# 使用方法：
#   .\setup_claude_code.ps1
#   .\setup_claude_code.ps1 -Help

param(
    [switch]$Help
)

# 设置控制台编码为 UTF-8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# 显示帮助信息
if ($Help) {
    Write-Host "Claude Code Windows 安装脚本" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "此脚本会自动：" -ForegroundColor White
    Write-Host "  1. 检测并安装 WSL2 + Ubuntu" -ForegroundColor White
    Write-Host "  2. 引导用户在 WSL2 中完成安装" -ForegroundColor White
    Write-Host ""
    Write-Host "用法: .\setup_claude_code.ps1 [-Help]" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "注意事项：" -ForegroundColor Yellow
    Write-Host "  • 需要 Windows 10 版本 2004+ 或 Windows 11" -ForegroundColor White
    Write-Host "  • 首次安装 WSL2 需要重启计算机" -ForegroundColor White
    Write-Host "  • 需要管理员权限安装 WSL2" -ForegroundColor White
    Write-Host "  • 安装完成后，请在 WSL2 中使用 Claude Code" -ForegroundColor White
    Write-Host ""
    exit 0
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Claude Code Windows 安装向导" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 检查是否以管理员权限运行
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# 函数：检测 WSL2 是否已安装
function Test-WSL2Installed {
    try {
        $wslVersion = wsl --version 2>&1
        if ($LASTEXITCODE -eq 0) {
            return $true
        }
        return $false
    } catch {
        return $false
    }
}

# 函数：检测 Ubuntu 是否已安装
function Test-UbuntuInstalled {
    try {
        $distros = wsl --list --quiet 2>&1
        if ($distros -match "Ubuntu") {
            return $true
        }
        return $false
    } catch {
        return $false
    }
}

# 函数：获取 WSL2 中的用户名
function Get-WSLUsername {
    try {
        $username = wsl whoami 2>&1
        if ($LASTEXITCODE -eq 0) {
            return $username.Trim()
        }
        return $null
    } catch {
        return $null
    }
}

# 步骤 1：检测 WSL2
Write-Host "[1/3] 检测 WSL2 环境..." -ForegroundColor Yellow
Write-Host ""

if (Test-WSL2Installed) {
    Write-Host "  ✅ WSL2 已安装" -ForegroundColor Green
} else {
    Write-Host "  ⚠️  WSL2 未安装" -ForegroundColor Yellow
    Write-Host ""

    if (-not $isAdmin) {
        Write-Host "[ERROR] 安装 WSL2 需要管理员权限" -ForegroundColor Red
        Write-Host ""
        Write-Host "请以管理员身份运行此脚本：" -ForegroundColor Yellow
        Write-Host "  1. 右键点击 PowerShell" -ForegroundColor White
        Write-Host "  2. 选择 '以管理员身份运行'" -ForegroundColor White
        Write-Host "  3. 重新执行此脚本" -ForegroundColor White
        Write-Host ""
        exit 1
    }

    Write-Host "  正在安装 WSL2 + Ubuntu..." -ForegroundColor Cyan
    Write-Host "  （这可能需要几分钟，请耐心等待）" -ForegroundColor White
    Write-Host ""

    # 安装 WSL2
    wsl --install -d Ubuntu

    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "[ERROR] WSL2 安装失败" -ForegroundColor Red
        Write-Host ""
        Write-Host "可能的原因：" -ForegroundColor Yellow
        Write-Host "  1. Windows 版本过低（需要 Windows 10 版本 2004+ 或 Windows 11）" -ForegroundColor White
        Write-Host "  2. 虚拟化功能未启用（需要在 BIOS 中启用 VT-x/AMD-V）" -ForegroundColor White
        Write-Host "  3. 网络连接问题" -ForegroundColor White
        Write-Host ""
        Write-Host "请参考官方文档：https://docs.microsoft.com/zh-cn/windows/wsl/install" -ForegroundColor Cyan
        Write-Host ""
        exit 1
    }

    Write-Host ""
    Write-Host "  ✅ WSL2 安装成功" -ForegroundColor Green
    Write-Host ""
    Write-Host "⚠️  重要提示：" -ForegroundColor Yellow
    Write-Host "  WSL2 首次安装需要重启计算机才能生效" -ForegroundColor White
    Write-Host ""

    $restart = Read-Host "是否现在重启计算机？(Y/n)"
    if ($restart -eq "" -or $restart -eq "Y" -or $restart -eq "y") {
        Write-Host ""
        Write-Host "  正在重启计算机..." -ForegroundColor Cyan
        Write-Host "  重启后请重新运行此脚本完成配置" -ForegroundColor Yellow
        Write-Host ""
        Start-Sleep -Seconds 3
        Restart-Computer -Force
        exit 0
    } else {
        Write-Host ""
        Write-Host "  请手动重启计算机后，重新运行此脚本" -ForegroundColor Yellow
        Write-Host ""
        exit 0
    }
}

# 步骤 2：检测 Ubuntu
Write-Host ""
Write-Host "[2/3] 检测 Ubuntu 发行版..." -ForegroundColor Yellow
Write-Host ""

if (Test-UbuntuInstalled) {
    Write-Host "  ✅ Ubuntu 已安装" -ForegroundColor Green
} else {
    Write-Host "  ⚠️  Ubuntu 未安装，正在安装..." -ForegroundColor Yellow
    Write-Host ""

    wsl --install -d Ubuntu

    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "[ERROR] Ubuntu 安装失败" -ForegroundColor Red
        Write-Host "请手动安装：wsl --install -d Ubuntu" -ForegroundColor Yellow
        Write-Host ""
        exit 1
    }

    Write-Host ""
    Write-Host "  ✅ Ubuntu 安装成功" -ForegroundColor Green
    Write-Host ""
    Write-Host "  请按照提示设置 Ubuntu 用户名和密码" -ForegroundColor Yellow
    Write-Host "  设置完成后，请重新运行此脚本" -ForegroundColor Yellow
    Write-Host ""
    exit 0
}

# 步骤 3：检测 WSL2 用户
Write-Host ""
Write-Host "[3/3] 检测 WSL2 用户..." -ForegroundColor Yellow
Write-Host ""

$wslUsername = Get-WSLUsername
if (-not $wslUsername) {
    Write-Host "[ERROR] 无法获取 WSL2 用户名" -ForegroundColor Red
    Write-Host "请确保 Ubuntu 已正确配置" -ForegroundColor Yellow
    Write-Host ""
    exit 1
}

Write-Host "  ✅ WSL2 用户: $wslUsername" -ForegroundColor Green

# 获取当前脚本所在目录（Windows 路径）
$scriptDir = $PSScriptRoot
Write-Host ""
Write-Host "  项目目录: $scriptDir" -ForegroundColor White

# 转换为 WSL 路径
$wslPath = wsl wslpath -a "'$scriptDir'" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] 无法转换路径: $scriptDir" -ForegroundColor Red
    Write-Host ""
    exit 1
}

Write-Host "  WSL 路径: $wslPath" -ForegroundColor White

# 完成
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "  ✅ WSL2 环境准备完成！" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "📋 下一步操作：" -ForegroundColor Cyan
Write-Host ""
Write-Host "  1. 进入 WSL2 Ubuntu 环境" -ForegroundColor Yellow
Write-Host "     wsl" -ForegroundColor White
Write-Host ""
Write-Host "  2. 进入项目目录" -ForegroundColor Yellow
Write-Host "     cd $wslPath" -ForegroundColor White
Write-Host ""
Write-Host "  3. 执行安装脚本" -ForegroundColor Yellow
Write-Host "     bash setup_claude_code.sh" -ForegroundColor White
Write-Host ""
Write-Host "  或者，一键执行（推荐）：" -ForegroundColor Yellow
Write-Host "     wsl bash -c `"cd '$wslPath' && bash setup_claude_code.sh`"" -ForegroundColor White
Write-Host ""
Write-Host "💡 提示：" -ForegroundColor Cyan
Write-Host "  • Claude Code 将安装在 WSL2 的 Linux 环境中" -ForegroundColor White
Write-Host "  • 配置文件位置: /home/$wslUsername/.claude/" -ForegroundColor White
Write-Host "  • 日常使用请在 WSL2 中执行 'claude' 命令" -ForegroundColor White
Write-Host "  • 可以使用 Windows Terminal 获得更好的体验" -ForegroundColor White
Write-Host ""
Write-Host "📚 更多信息：" -ForegroundColor Cyan
Write-Host "  • 查看详细文档: README_WINDOWS.md" -ForegroundColor White
Write-Host "  • WSL2 官方文档: https://docs.microsoft.com/zh-cn/windows/wsl/" -ForegroundColor White
Write-Host ""

# 询问是否立即执行安装
Write-Host ""
$continue = Read-Host "是否现在执行安装脚本？(Y/n)"
if ($continue -eq "" -or $continue -eq "Y" -or $continue -eq "y") {
    Write-Host ""
    Write-Host "正在启动 WSL2 并执行安装脚本..." -ForegroundColor Cyan
    Write-Host ""
    wsl bash -c "cd '$wslPath' && bash setup_claude_code.sh"

    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "========================================" -ForegroundColor Green
        Write-Host "  ✅ 安装完成！" -ForegroundColor Green
        Write-Host "========================================" -ForegroundColor Green
        Write-Host ""
        Write-Host "🔧 使用方法：" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "  1. 进入 WSL2" -ForegroundColor Yellow
        Write-Host "     wsl" -ForegroundColor White
        Write-Host ""
        Write-Host "  2. 启动 Claude Code" -ForegroundColor Yellow
        Write-Host "     claude" -ForegroundColor White
        Write-Host ""
    } else {
        Write-Host ""
        Write-Host "[ERROR] 安装脚本执行失败" -ForegroundColor Red
        Write-Host "请检查错误信息并重试" -ForegroundColor Yellow
        Write-Host ""
    }
} else {
    Write-Host ""
    Write-Host "  请稍后手动执行安装脚本" -ForegroundColor Yellow
    Write-Host ""
}
