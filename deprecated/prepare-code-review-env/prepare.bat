@echo off
setlocal enabledelayedexpansion

REM 代码审查环境准备脚本 (Windows)
REM 智能处理分支切换、代码同步和变更管理

REM 全局变量
set "CURRENT_BRANCH="
set "DEFAULT_BRANCH="
set "STASHED=false"
set "STASH_ID="
set "ERROR_OCCURRED=false"

REM 日志记录
set "LOG_FILE=%TEMP%\prepare_env_log_%RANDOM%.txt"
echo. > "%LOG_FILE%"

REM 日志函数
:log
echo %1
echo %1 >> "%LOG_FILE%"
goto :eof

:error
echo ❌ %1
echo ❌ %1 >> "%LOG_FILE%"
set "ERROR_OCCURRED=true"
goto :eof

:success
echo ✅ %1
echo ✅ %1 >> "%LOG_FILE%"
goto :eof

:warning
echo ⚠️  %1
echo ⚠️  %1 >> "%LOG_FILE%"
goto :eof

:info
echo 📍 %1
echo 📍 %1 >> "%LOG_FILE%"
goto :eof

REM 检查是否在Git仓库中
:check_git_repository
git rev-parse --git-dir >nul 2>&1
if errorlevel 1 (
    call :error "当前目录不是Git仓库"
    exit /b 1
)
goto :eof

REM 检查Git命令是否可用
:check_git_available
git --version >nul 2>&1
if errorlevel 1 (
    call :error "Git未安装或不在PATH中"
    exit /b 1
)
goto :eof

REM 检查网络连接
:check_network
ping -n 1 8.8.8.8 >nul 2>&1
if errorlevel 1 (
    call :warning "网络连接可能有问题，pull操作可能会失败"
)
goto :eof

REM 获取当前分支
:get_current_branch
for /f "tokens=*" %%i in ('git branch --show-current 2^>nul') do set "CURRENT_BRANCH=%%i"
if "!CURRENT_BRANCH!"=="" (
    for /f "tokens=*" %%i in ('git rev-parse --abbrev-ref HEAD 2^>nul') do set "CURRENT_BRANCH=%%i"
)
if "!CURRENT_BRANCH!"=="" (
    call :error "无法获取当前分支信息"
    exit /b 1
)
call :log "当前分支: !CURRENT_BRANCH!"
goto :eof

REM 获取默认分支
:get_default_branch
REM 方法1：通过remote show获取
for /f "tokens=5" %%i in ('git remote show origin 2^>nul ^| findstr "HEAD branch"') do set "DEFAULT_BRANCH=%%i"

REM 如果方法1失败，尝试其他方法
if "!DEFAULT_BRANCH!"=="" (
    REM 方法2：检查常见的默认分支名称（远程）
    for %%b in (main master develop) do (
        git show-ref --verify --quiet refs/remotes/origin/%%b >nul 2>&1
        if not errorlevel 1 (
            set "DEFAULT_BRANCH=%%b"
            goto :default_branch_found
        )
    )
)

REM 如果远程方法都失败，尝试本地分支
if "!DEFAULT_BRANCH!"=="" (
    REM 方法3：检查常见的默认分支名称（本地）
    for %%b in (main master develop) do (
        git show-ref --verify --quiet refs/heads/%%b >nul 2>&1
        if not errorlevel 1 (
            set "DEFAULT_BRANCH=%%b"
            goto :default_branch_found
        )
    )
)

:default_branch_found
REM 如果还是失败，使用当前已知的分支
if "!DEFAULT_BRANCH!"=="" (
    call :warning "无法确定默认分支，使用'master'作为默认分支"
    set "DEFAULT_BRANCH=master"
)
call :log "默认分支: !DEFAULT_BRANCH!"
goto :eof

REM 检查是否有未提交的变更
:check_uncommitted_changes
git diff-index --quiet HEAD -- >nul 2>&1
if errorlevel 1 exit /b 0
git diff-files --quiet >nul 2>&1
if errorlevel 1 exit /b 0
exit /b 1

REM Stash操作
:stash_changes
call :check_uncommitted_changes
if not errorlevel 1 (
    call :log "发现未提交的更改，正在stash..."

    REM 创建stash
    for /f "tokens=*" %%i in ('git stash push -m "Auto-stashed by code review before analysis" --include-untracked 2^>nul ^| findstr "stash@{[0-9]*}"') do set "STASH_ID=%%i"
    if "!STASH_ID!"=="" set "STASH_ID=stash@{0}"

    REM 验证stash是否成功
    git stash list | findstr "!STASH_ID!" >nul 2>&1
    if not errorlevel 1 (
        call :log "Stash成功: !STASH_ID!"
        set "STASHED=true"
    ) else (
        call :error "Stash操作失败"
        exit /b 1
    )
) else (
    call :log "没有未提交的更改需要stash"
    set "STASHED=false"
)
goto :eof

REM 拉取最新代码
:pull_latest_code
set "branch=%~1"

REM 检查是否有远程仓库
git remote | findstr "origin" >nul 2>&1
if errorlevel 1 (
    call :warning "没有远程仓库，跳过拉取最新代码"
    exit /b 0
)

call :log "拉取 !branch! 分支的最新代码..."

REM 先fetch确保本地引用最新
git fetch origin !branch! >nul 2>&1
if errorlevel 1 (
    call :warning "Fetch操作失败，尝试直接pull..."
)

REM 执行pull操作
git pull origin !branch! >nul 2>&1
if errorlevel 1 (
    call :warning "Pull操作遇到问题，可能存在冲突或网络问题"
    REM 继续执行，让用户知道有潜在问题
) else (
    call :log "成功拉取 !branch! 分支最新代码"
)
goto :eof

REM 切换分支
:switch_branch
set "target_branch=%~1"
call :log "切换到 !target_branch! 分支..."

git checkout !target_branch! >nul 2>&1
if errorlevel 1 (
    call :error "切换到 !target_branch! 分支失败"
    exit /b 1
)

call :log "成功切换到 !target_branch! 分支"
goto :eof

REM 恢复stash
:restore_stash
if "!STASHED!"=="true" if not "!STASH_ID!"=="" (
    call :log "恢复之前stash的更改..."

    REM 尝试应用stash
    git stash pop !STASH_ID! >nul 2>&1
    if not errorlevel 1 (
        call :log "成功恢复stash的更改"
    ) else (
        REM 如果有冲突，优先保留本地变更
        call :warning "Stash应用时遇到冲突，优先保留本地变更..."
        git stash apply !STASH_ID! --index >nul 2>&1
        if not errorlevel 1 (
            call :log "成功应用stash（保留本地变更）"
        ) else (
            call :error "无法恢复stash的更改，请手动处理"
            call :log "可以使用 'git stash list' 查看stash列表"
            call :log "使用 'git stash pop' 手动恢复更改"
            exit /b 1
        )
    )
)
goto :eof

REM 回滚操作
:rollback_operations
call :log "开始回滚操作..."

REM 尝试回到原始分支
if not "!CURRENT_BRANCH!"=="" (
    call :log "切换回原分支: !CURRENT_BRANCH!"
    git checkout !CURRENT_BRANCH! >nul 2>&1
)

REM 如果stash了但操作失败，保留stash让用户手动处理
if "!STASHED!"=="true" (
    call :warning "操作过程中出现错误，stash的更改已保留"
    call :log "请使用 'git stash pop' 手动恢复更改"
)
goto :eof

REM 生成代码变更摘要（比较当前分支与默认分支）
:generate_diff_summary
call :log "生成代码变更摘要..."

REM 获取当前分支与默认分支的diff统计
set "diff_stats="
for /f "tokens=*" %%i in ('git diff --stat --shortstat !DEFAULT_BRANCH!...!CURRENT_BRANCH! 2^>nul') do set "diff_stats=%%i"
if "!diff_stats!"=="" set "diff_stats=无变更"

echo.
echo 📊 代码变更摘要 (!CURRENT_BRANCH! ← !DEFAULT_BRANCH!):

if not "!diff_stats!"=="无变更" (
    REM 显示修改的文件列表
    for /f "tokens=1,2*" %%a in ('git diff --name-status !DEFAULT_BRANCH!...!CURRENT_BRANCH! 2^>nul') do (
        set "status=%%a"
        set "file=%%b"

        if "!status!"=="A" (
            echo   ➕ 新增: !file!
        ) else if "!status!"=="M" (
            echo   📝 修改: !file!
        ) else if "!status!"=="D" (
            echo   ❌ 删除: !file!
        ) else if "!status!"=="R" (
            echo   🔄 重命名: !file!
        ) else (
            echo   📄 !file!
        )
    )

    echo.
    echo 📈 统计: !diff_stats!
) else (
    echo   无代码变更
)

echo.
goto :eof

REM 完整的代码变更内容（比较当前分支与默认分支）
:generate_full_diff
echo.
echo 📋 完整代码变更内容 (!CURRENT_BRANCH! ← !DEFAULT_BRANCH!):
echo ─────────────────────────────────

REM 显示当前分支与默认分支的完整diff内容
git diff --color=always !DEFAULT_BRANCH!...!CURRENT_BRANCH! 2>nul
if errorlevel 1 (
    echo 无法生成完整diff内容
)

echo ─────────────────────────────────
echo.
goto :eof

REM 显示操作日志
:show_operation_log
if exist "%LOG_FILE%" (
    echo.
    echo 📝 操作日志:
    for /f "usebackq tokens=*" %%i in ("%LOG_FILE%") do (
        echo   %%i
    )
    echo.
)
goto :eof

REM 清理函数
:cleanup
if !ERRORLEVEL! neq 0 (
    call :error "脚本执行失败，正在回滚..."
    call :rollback_operations
    call :show_operation_log
    if exist "%LOG_FILE%" del "%LOG_FILE%"
    exit /b !ERRORLEVEL!
)
goto :eof

REM 主执行流程
:main
echo 🚀 开始准备代码审查环境...
echo.

REM 预检查
call :check_git_available
if errorlevel 1 exit /b 1
call :check_git_repository
if errorlevel 1 exit /b 1
call :check_network

REM 获取分支信息
call :get_current_branch
if errorlevel 1 exit /b 1
call :get_default_branch
if errorlevel 1 exit /b 1

REM 检查是否已在默认分支
if "!CURRENT_BRANCH!"=="!DEFAULT_BRANCH!" (
    call :warning "当前已在默认分支上，直接拉取最新代码..."
    call :pull_latest_code "!DEFAULT_BRANCH!"
    if errorlevel 1 set "ERROR_OCCURRED=true"
) else (
    REM Stash未提交的变更
    call :stash_changes
    if errorlevel 1 set "ERROR_OCCURRED=true"

    REM 切换到默认分支并拉取最新代码
    call :switch_branch "!DEFAULT_BRANCH!"
    if not errorlevel 1 (
        call :pull_latest_code "!DEFAULT_BRANCH!"
        if errorlevel 1 set "ERROR_OCCURRED=true"
    ) else (
        set "ERROR_OCCURRED=true"
    )

    REM 切换回原分支
    call :switch_branch "!CURRENT_BRANCH!"
    if errorlevel 1 set "ERROR_OCCURRED=true"

    REM 恢复stash的更改
    call :restore_stash
    if errorlevel 1 set "ERROR_OCCURRED=true"
)

REM 生成报告
if "!ERROR_OCCURRED!"=="false" (
    call :success "代码审查环境准备完成！"
)

REM 显示变更摘要和完整diff
call :generate_diff_summary
call :generate_full_diff

REM 显示操作日志（如果需要详细信息）
if "%1"=="--verbose" (
    call :show_operation_log
)

echo 🎉 现在可以安全地进行代码审查了！

REM 清理临时文件
if exist "%LOG_FILE%" del "%LOG_FILE%"
goto :eof

REM 解析命令行参数
if "%1"=="--help" goto :show_help
if "%1"=="-h" goto :show_help
goto :main

:show_help
echo 代码审查环境准备脚本
echo.
echo 用法: %0 [--verbose] [--help]
echo.
echo 选项:
echo   --verbose     显示详细操作日志
echo   --help        显示此帮助信息
echo.
echo 功能:
echo   • 自动stash未提交的变更
echo   • 切换到默认分支并拉取最新代码
echo   • 返回原分支并恢复变更
echo   • 生成代码变更报告
echo.
goto :eof