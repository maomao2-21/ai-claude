# 代码审查环境准备脚本 (Windows PowerShell)
# 智能处理分支切换、代码同步和变更管理

param(
    [switch]$Verbose = $false,
    [switch]$Help = $false
)

# 颜色定义
$RED = "`e[31m"
$GREEN = "`e[32m"
$YELLOW = "`e[33m"
$BLUE = "`e[34m"
$NC = "`e[0m" # No Color

# 全局变量
$CURRENT_BRANCH = ""
$DEFAULT_BRANCH = ""
$STASHED = $false
$STASH_ID = ""
$OPERATION_LOG = @()

# 超时配置（秒），可通过环境变量覆盖
$GIT_TIMEOUT = if ($env:GIT_TIMEOUT) { [int]$env:GIT_TIMEOUT } else { 60 }

# 日志函数
function Write-Log {
    param([string]$Message)
    Write-Host $Message
    $global:OPERATION_LOG += $Message
}

function Write-Error {
    param([string]$Message)
    Write-Host "${RED}❌ $Message${NC}" -ForegroundColor Red
    $global:OPERATION_LOG += "❌ $Message"
}

function Write-Success {
    param([string]$Message)
    Write-Host "${GREEN}✅ $Message${NC}" -ForegroundColor Green
    $global:OPERATION_LOG += "✅ $Message"
}

function Write-Warning {
    param([string]$Message)
    Write-Host "${YELLOW}⚠️  $Message${NC}" -ForegroundColor Yellow
    $global:OPERATION_LOG += "⚠️  $Message"
}

function Write-Info {
    param([string]$Message)
    Write-Host "${BLUE}📍 $Message${NC}" -ForegroundColor Blue
    $global:OPERATION_LOG += "📍 $Message"
}

# 检查是否在Git仓库中
function Check-GitRepository {
    try {
        git rev-parse --git-dir | Out-Null
    } catch {
        Write-Error "当前目录不是Git仓库"
        exit 1
    }
}

# 检查Git命令是否可用
function Check-GitAvailable {
    try {
        git --version | Out-Null
    } catch {
        Write-Error "Git未安装或不在PATH中"
        exit 1
    }
}

# 检查网络连接
function Check-Network {
    try {
        Test-Connection -ComputerName "8.8.8.8" -Count 1 -Quiet | Out-Null
    } catch {
        Write-Warning "网络连接可能有问题，pull操作可能会失败"
    }
}

# 获取当前分支
function Get-CurrentBranch {
    try {
        $global:CURRENT_BRANCH = git branch --show-current 2>$null
        if (-not $global:CURRENT_BRANCH) {
            $global:CURRENT_BRANCH = git rev-parse --abbrev-ref HEAD 2>$null
        }
        if (-not $global:CURRENT_BRANCH) {
            Write-Error "无法获取当前分支信息"
            exit 1
        }
        Write-Log "当前分支: $global:CURRENT_BRANCH"
    } catch {
        Write-Error "获取当前分支失败: $_"
        exit 1
    }
}

# 获取默认分支
function Get-DefaultBranch {
    # 方法1：通过remote show获取
    try {
        $output = git remote show origin 2>$null | Select-String "HEAD branch"
        if ($output) {
            $global:DEFAULT_BRANCH = $output.ToString().Split()[-1]
        }
    } catch { }

    # 如果方法1失败，尝试其他方法
    if (-not $global:DEFAULT_BRANCH) {
        # 方法2：检查常见的默认分支名称（远程）
        $commonBranches = @("main", "master", "develop")
        foreach ($branch in $commonBranches) {
            try {
                git show-ref --verify --quiet "refs/remotes/origin/$branch" 2>$null | Out-Null
                if ($LASTEXITCODE -eq 0) {
                    $global:DEFAULT_BRANCH = $branch
                    break
                }
            } catch { }
        }
    }

    # 如果远程方法都失败，尝试本地分支
    if (-not $global:DEFAULT_BRANCH) {
        # 方法3：检查常见的默认分支名称（本地）
        $commonBranches = @("main", "master", "develop")
        foreach ($branch in $commonBranches) {
            try {
                git show-ref --verify --quiet "refs/heads/$branch" 2>$null | Out-Null
                if ($LASTEXITCODE -eq 0) {
                    $global:DEFAULT_BRANCH = $branch
                    break
                }
            } catch { }
        }
    }

    # 如果还是失败，使用当前已知的分支
    if (-not $global:DEFAULT_BRANCH) {
        Write-Warning "无法确定默认分支，使用'master'作为默认分支"
        $global:DEFAULT_BRANCH = "master"
    }

    Write-Log "默认分支: $global:DEFAULT_BRANCH"
}

# 检查是否有未提交的变更
function Check-UncommittedChanges {
    try {
        git diff-index --quiet HEAD -- 2>$null
        if ($LASTEXITCODE -ne 0) { return $true }

        git diff-files --quiet 2>$null
        if ($LASTEXITCODE -ne 0) { return $true }

        return $false
    } catch {
        return $true
    }
}

# Stash操作
function Stash-Changes {
    if (Check-UncommittedChanges) {
        Write-Log "发现未提交的更改，正在stash..."

        try {
            # 创建stash并获取stash ID
            $output = git stash push -m "Auto-stashed by code review before analysis" --include-untracked 2>$null
            if ($output -match 'stash@{(\d+)}') {
                $global:STASH_ID = "stash@{$($matches[1])}"
            } else {
                $global:STASH_ID = "stash@{0}"
            }
            $global:STASHED = $true

            # 验证stash是否成功
            git stash list | Select-String $global:STASH_ID | Out-Null
            if ($?) {
                Write-Log "Stash成功: $global:STASH_ID"
            } else {
                Write-Error "Stash操作失败"
                exit 1
            }
        } catch {
            Write-Error "Stash操作失败: $_"
            exit 1
        }
    } else {
        Write-Log "没有未提交的更改需要stash"
        $global:STASHED = $false
    }
}

# 拉取最新代码
function Pull-LatestCode {
    param([string]$Branch)

    # 检查是否有远程仓库
    try {
        $remotes = git remote
        if ($remotes -notcontains "origin") {
            Write-Warning "没有远程仓库，跳过拉取最新代码"
            return
        }
    } catch { }

    Write-Log "拉取 $Branch 分支的最新代码...（超时: ${GIT_TIMEOUT}秒）"

    # 先fetch确保本地引用最新
    try {
        git fetch origin $Branch 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Fetch操作失败，尝试直接pull..."
        }
    } catch {
        Write-Warning "Fetch操作失败，尝试直接pull..."
    }

    # 执行pull操作
    try {
        git pull origin $Branch 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Pull操作遇到问题，可能存在冲突或网络问题"
        } else {
            Write-Log "成功拉取 $Branch 分支最新代码"
        }
    } catch {
        Write-Warning "Pull操作遇到问题，可能存在冲突或网络问题"
    }
}

# 切换分支
function Switch-Branch {
    param([string]$TargetBranch)

    Write-Log "切换到 $TargetBranch 分支..."

    try {
        git checkout $TargetBranch 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Error "切换到 $TargetBranch 分支失败"
            exit 1
        }
        Write-Log "成功切换到 $TargetBranch 分支"
    } catch {
        Write-Error "切换分支失败: $_"
        exit 1
    }
}

# 恢复stash
function Restore-Stash {
    if ($global:STASHED -and $global:STASH_ID) {
        Write-Log "恢复之前stash的更改..."

        try {
            # 尝试应用stash
            git stash pop $global:STASH_ID 2>$null
            if ($LASTEXITCODE -eq 0) {
                Write-Log "成功恢复stash的更改"
            } else {
                # 如果有冲突，优先保留本地变更
                Write-Warning "Stash应用时遇到冲突，优先保留本地变更..."
                git stash apply $global:STASH_ID --index 2>$null
                if ($LASTEXITCODE -eq 0) {
                    Write-Log "成功应用stash（保留本地变更）"
                } else {
                    Write-Error "无法恢复stash的更改，请手动处理"
                    Write-Log "可以使用 'git stash list' 查看stash列表"
                    Write-Log "使用 'git stash pop' 手动恢复更改"
                    exit 1
                }
            }
        } catch {
            Write-Error "恢复stash失败: $_"
            exit 1
        }
    }
}

# 生成代码变更摘要（比较当前分支与默认分支）
function Generate-DiffSummary {
    Write-Log "生成代码变更摘要..."

    Write-Host ""
    Write-Host "📊 代码变更摘要 ($global:CURRENT_BRANCH ← $global:DEFAULT_BRANCH):"

    # 获取当前分支与默认分支的diff统计
    try {
        $diffStats = git diff --stat --shortstat "$global:DEFAULT_BRANCH...$global:CURRENT_BRANCH" 2>$null
        if (-not $diffStats) {
            Write-Host "   无代码变更"
            return
        }

        # 获取修改的文件列表
        $fileChanges = git diff --name-status "$global:DEFAULT_BRANCH...$global:CURRENT_BRANCH" 2>$null
        if ($fileChanges) {
            foreach ($line in $fileChanges) {
                $parts = $line -split '\t'
                $status = $parts[0]
                $file = $parts[1]

                switch ($status) {
                    "A" { Write-Host "  ➕ 新增: $file" }
                    "M" { Write-Host "  📝 修改: $file" }
                    "D" { Write-Host "  ❌ 删除: $file" }
                    "R" { Write-Host "  🔄 重命名: $file" }
                    default { Write-Host "  📄 $file" }
                }
            }
        }

        Write-Host ""
        Write-Host "📈 统计: $diffStats"
    } catch {
        Write-Host "   无法生成变更摘要"
    }

    Write-Host ""
}

# 完整的代码变更内容（比较当前分支与默认分支）
function Generate-FullDiff {
    Write-Host ""
    Write-Host "📋 完整代码变更内容 ($global:CURRENT_BRANCH ← $global:DEFAULT_BRANCH):"
    Write-Host "─────────────────────────────────"

    try {
        git diff "$global:DEFAULT_BRANCH...$global:CURRENT_BRANCH" 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Host "无法生成完整diff内容"
        }
    } catch {
        Write-Host "无法生成完整diff内容"
    }

    Write-Host "─────────────────────────────────"
    Write-Host ""
}

# 显示操作日志
function Show-OperationLog {
    if ($global:OPERATION_LOG.Count -gt 0) {
        Write-Host ""
        Write-Host "📝 操作日志:"
        foreach ($logEntry in $global:OPERATION_LOG) {
            Write-Host "  $logEntry"
        }
        Write-Host ""
    }
}

# 显示帮助信息
function Show-Help {
    Write-Host "代码审查环境准备脚本"
    Write-Host ""
    Write-Host "用法: .\prepare.ps1 [-Verbose] [-Help]"
    Write-Host ""
    Write-Host "选项:"
    Write-Host "  -Verbose     显示详细操作日志"
    Write-Host "  -Help        显示此帮助信息"
    Write-Host ""
    Write-Host "功能:"
    Write-Host "  • 自动stash未提交的变更"
    Write-Host "  • 切换到默认分支并拉取最新代码"
    Write-Host "  • 返回原分支并恢复变更"
    Write-Host "  • 生成代码变更报告"
    Write-Host ""
}

# 主执行流程
function Main {
    Write-Host "🚀 开始准备代码审查环境..."
    Write-Host ""

    # 预检查
    Check-GitAvailable
    Check-GitRepository
    Check-Network

    # 获取分支信息
    Get-CurrentBranch
    Get-DefaultBranch

    # 检查是否已在默认分支
    if ($global:CURRENT_BRANCH -eq $global:DEFAULT_BRANCH) {
        Write-Warning "当前已在默认分支上，直接拉取最新代码..."
        Pull-LatestCode $global:DEFAULT_BRANCH
    } else {
        # Stash未提交的变更
        Stash-Changes

        # 切换到默认分支并拉取最新代码
        Switch-Branch $global:DEFAULT_BRANCH
        Pull-LatestCode $global:DEFAULT_BRANCH

        # 切换回原分支
        Switch-Branch $global:CURRENT_BRANCH

        # 恢复stash的更改
        Restore-Stash
    }

    # 生成报告
    Write-Success "代码审查环境准备完成！"

    # 显示变更摘要和完整diff
    Generate-DiffSummary
    Generate-FullDiff

    # 显示操作日志（如果需要详细信息）
    if ($Verbose) {
        Show-OperationLog
    }

    Write-Host "🎉 现在可以安全地进行代码审查了！"
}

# 程序入口
if ($Help) {
    Show-Help
    exit 0
}

try {
    Main
} catch {
    Write-Error "脚本执行失败: $_"
    Write-Host ""
    Write-Host "请检查以下可能的问题："
    Write-Host "1. 确保Git已正确安装并添加到PATH"
    Write-Host "2. 确保当前目录是Git仓库"
    Write-Host "3. 检查网络连接"
    Write-Host "4. 检查是否有未解决的冲突"
    exit 1
}