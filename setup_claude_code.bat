@echo off
setlocal

REM Claude Code 安装和配置脚本 (BAT 启动器)
REM 获取脚本所在目录
set "SCRIPT_DIR=%~dp0"

REM 检查 PowerShell 是否可用
where powershell >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] 未找到 PowerShell，请确保已安装 PowerShell。
    pause
    exit /b 1
)

echo [INFO] 正在启动 PowerShell 安装脚本...
echo.

REM 转发所有参数给 PowerShell 脚本
REM 使用 -ExecutionPolicy Bypass 绕过执行策略
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%setup_claude_code.ps1" %*

if %errorlevel% neq 0 (
    echo [ERROR] 脚本执行失败 (退出码: %errorlevel%)
    pause
    exit /b %errorlevel%
)

endlocal
