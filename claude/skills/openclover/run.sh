#!/bin/bash
# ==============================================================================
# OpenClover 代码覆盖率工具
# 用法: ./run.sh <command> [options]
#
# 子命令:
#   setup                检查并配置 POM 中的 OpenClover 插件
#   run <TestClass>      运行覆盖率测试（只执行 *MockTest 类）
#   summary              输出覆盖率摘要（JSON格式）
#   open                 打开 HTML 覆盖率报告
#
# 选项:
#   -p, --profile        Spring 配置环境（默认: dev）
#   -a, --aggregate      强制生成聚合报告（多模块项目自动启用）
#   -t, --target         过滤特定类的覆盖率
#   -h, --help           显示帮助信息
# ==============================================================================

set -e

# 脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# 项目根目录（使用当前工作目录，而非脚本所在目录）
PROJECT_ROOT="${PROJECT_ROOT:-$(pwd)}"

# 默认参数
PROFILE="dev"
AGGREGATE=""  # 空表示自动检测
TARGET_CLASS=""

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

log_debug() {
    echo -e "${CYAN}[DEBUG]${NC} $1"
}

# ==============================================================================
# 依赖检查和自动安装
# ==============================================================================
check_and_install_java() {
    if command -v java &> /dev/null; then
        return 0
    fi

    log_warn "未检测到 Java，正在尝试自动安装..."

    if [[ "$OSTYPE" == "darwin"* ]]; then
        if command -v brew &> /dev/null; then
            log_info "使用 Homebrew 安装 Zulu JDK 8..."
            brew install --cask zulu8 2>/dev/null || brew install openjdk@8
            export JAVA_HOME=$(/usr/libexec/java_home -v 1.8 2>/dev/null || echo "/opt/homebrew/opt/openjdk@8")
            export PATH="$JAVA_HOME/bin:$PATH"
        else
            log_error "未找到 Homebrew，请先安装: https://brew.sh/"
            return 1
        fi
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if command -v apt-get &> /dev/null; then
            sudo apt-get update && sudo apt-get install -y openjdk-8-jdk
        elif command -v yum &> /dev/null; then
            sudo yum install -y java-1.8.0-openjdk-devel
        else
            log_error "不支持的 Linux 发行版"
            return 1
        fi
    else
        log_error "不支持的操作系统: $OSTYPE"
        return 1
    fi

    command -v java &> /dev/null
}

check_and_install_maven() {
    if command -v mvn &> /dev/null; then
        return 0
    fi

    log_warn "未检测到 Maven，正在尝试自动安装..."

    if [[ "$OSTYPE" == "darwin"* ]]; then
        if command -v brew &> /dev/null; then
            brew install maven
        else
            log_error "未找到 Homebrew"
            return 1
        fi
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if command -v apt-get &> /dev/null; then
            sudo apt-get update && sudo apt-get install -y maven
        elif command -v yum &> /dev/null; then
            sudo yum install -y maven
        else
            log_error "不支持的 Linux 发行版"
            return 1
        fi
    else
        log_error "不支持的操作系统: $OSTYPE"
        return 1
    fi

    command -v mvn &> /dev/null
}

ensure_dependencies() {
    check_and_install_java || { log_error "Java 安装失败"; return 1; }
    check_and_install_maven || { log_error "Maven 安装失败"; return 1; }
}

show_help() {
    cat << 'EOF'
OpenClover 代码覆盖率工具

用法: bash run.sh <command> [options]

子命令:
  setup                检查并配置 POM 中的 OpenClover 插件（自动修复缺失配置）
  run <TestClass>      运行覆盖率测试（只执行 *MockTest 类）
  summary              输出覆盖率摘要（JSON格式，供 AI 解析）
  open                 打开 HTML 覆盖率报告

选项:
  -p, --profile <env>  Spring 配置环境（默认: dev）
  -a, --aggregate      强制生成聚合报告（多模块项目自动启用）
  -t, --target <class> 过滤特定类的覆盖率（用于 summary）
  -h, --help           显示帮助信息

示例:
  # 检查并配置 OpenClover
  bash run.sh setup

  # 运行单个测试类的覆盖率
  bash run.sh run UserServiceMockTest

  # 使用 QA 环境运行
  bash run.sh run -p qa UserServiceMockTest

  # 多模块项目自动生成聚合报告（无需 -a 参数）
  bash run.sh run UserServiceMockTest

  # 单模块项目强制生成聚合报告
  bash run.sh run -a UserServiceMockTest

  # 查看覆盖率摘要
  bash run.sh summary

  # 查看特定类的覆盖率
  bash run.sh summary -t UserService

  # 打开 HTML 报告
  bash run.sh open

EOF
}

# ==============================================================================
# 检查 OpenClover 是否已配置（静默检查，返回 0 表示已配置）
# ==============================================================================
check_clover_configured() {
    cd "$PROJECT_ROOT"

    # 检查 POM 中是否有 clover 配置
    if [ -f "./pom.xml" ]; then
        if grep -q "clover-maven-plugin" "./pom.xml"; then
            # 进一步验证配置是否有效
            if mvn clover:setup -q 2>/dev/null; then
                return 0
            fi
        fi
    fi
    return 1
}

# ==============================================================================
# 自动配置 OpenClover（在 run 命令中自动调用）
# ==============================================================================
ensure_clover_configured() {
    # 先检查 Java 和 Maven 依赖
    ensure_dependencies || return 1

    if check_clover_configured; then
        log_info "OpenClover 已配置"
        return 0
    fi

    log_warn "检测到 OpenClover 未配置，正在自动配置..."
    cmd_setup
}

# ==============================================================================
# setup 子命令：检查并配置 POM
# ==============================================================================
cmd_setup() {
    log_step "检查 OpenClover 插件配置..."
    cd "$PROJECT_ROOT"

    # 检测项目类型
    local pom_count=$(find . -name "pom.xml" -type f | wc -l)
    local is_multi_module=false

    if [ "$pom_count" -gt 1 ]; then
        is_multi_module=true
        log_info "检测到多模块项目（${pom_count} 个 POM 文件）"
    else
        log_info "检测到单模块项目"
    fi

    # OpenClover 插件完整配置
    local clover_plugin='            <plugin>
                <groupId>org.openclover</groupId>
                <artifactId>clover-maven-plugin</artifactId>
                <version>4.4.1</version>
                <configuration>
                    <generateHtml>true</generateHtml>
                    <generateXml>true</generateXml>
                    <generatePdf>false</generatePdf>
                    <excludes>
                        <exclude>**/dto/**</exclude>
                        <exclude>**/vo/**</exclude>
                        <exclude>**/entity/**</exclude>
                        <exclude>**/po/**</exclude>
                        <exclude>**/config/**</exclude>
                        <exclude>**/Application.java</exclude>
                        <exclude>**/*Application.java</exclude>
                        <exclude>**/*Config.java</exclude>
                        <exclude>**/*Configuration.java</exclude>
                    </excludes>
                </configuration>
            </plugin>'

    # 检查根 POM 配置
    local root_pom="./pom.xml"
    local need_manual_config=false

    if [ -f "$root_pom" ]; then
        if grep -q "clover-maven-plugin" "$root_pom"; then
            log_info "根 POM 已配置 OpenClover 插件"
        else
            log_warn "根 POM 缺少 OpenClover 配置，尝试自动添加..."

            # 尝试自动添加配置
            if "$is_multi_module"; then
                # 多模块项目：添加到 pluginManagement
                if grep -q "<pluginManagement>" "$root_pom" && grep -q "</plugins>" "$root_pom"; then
                    # 在 pluginManagement 的 </plugins> 之前插入
                    # 使用 awk 来精确定位 pluginManagement 内的 </plugins>
                    local temp_file=$(mktemp)
                    awk -v plugin="$clover_plugin" '
                    /<pluginManagement>/ { in_pm=1 }
                    /<\/pluginManagement>/ { in_pm=0 }
                    in_pm && /<\/plugins>/ && !inserted {
                        print plugin
                        inserted=1
                    }
                    { print }
                    ' "$root_pom" > "$temp_file"

                    if grep -q "clover-maven-plugin" "$temp_file"; then
                        mv "$temp_file" "$root_pom"
                        log_info "已自动添加 OpenClover 到 pluginManagement"
                    else
                        rm "$temp_file"
                        need_manual_config=true
                    fi
                else
                    # 尝试在 build/plugins 中添加（兜底方案）
                    log_warn "未找到 pluginManagement，尝试添加到 build/plugins"
                    if grep -q "<build>" "$root_pom" && grep -q "<plugins>" "$root_pom"; then
                        local temp_file=$(mktemp)
                        awk -v plugin="$clover_plugin" '
                        /<build>/ { in_build=1 }
                        /<\/build>/ { in_build=0 }
                        in_build && /<\/plugins>/ && !inserted {
                            print plugin
                            inserted=1
                        }
                        { print }
                        ' "$root_pom" > "$temp_file"

                        if grep -q "clover-maven-plugin" "$temp_file"; then
                            mv "$temp_file" "$root_pom"
                            log_info "已自动添加 OpenClover 到 build/plugins"
                        else
                            rm "$temp_file"
                            need_manual_config=true
                        fi
                    else
                        need_manual_config=true
                    fi
                fi
            else
                # 单模块项目：添加到 build/plugins
                if grep -q "<build>" "$root_pom" && grep -q "<plugins>" "$root_pom"; then
                    # 在第一个 </plugins> 之前插入（build 内的）
                    local temp_file=$(mktemp)
                    awk -v plugin="$clover_plugin" '
                    /<build>/ { in_build=1 }
                    /<\/build>/ { in_build=0 }
                    in_build && /<\/plugins>/ && !inserted {
                        print plugin
                        inserted=1
                    }
                    { print }
                    ' "$root_pom" > "$temp_file"

                    if grep -q "clover-maven-plugin" "$temp_file"; then
                        mv "$temp_file" "$root_pom"
                        log_info "已自动添加 OpenClover 到 build/plugins"
                    else
                        rm "$temp_file"
                        need_manual_config=true
                    fi
                else
                    # 如果没有 build/plugins，尝试创建完整的 build 结构
                    log_warn "未找到 build/plugins 结构，尝试创建"
                    if grep -q "<project" "$root_pom"; then
                        local temp_file=$(mktemp)
                        # 在 </project> 之前插入完整的 build 结构
                        awk -v plugin="$clover_plugin" '
                        /<\/project>/ && !inserted {
                            print "    <build>"
                            print "        <plugins>"
                            print plugin
                            print "        </plugins>"
                            print "    </build>"
                            inserted=1
                        }
                        { print }
                        ' "$root_pom" > "$temp_file"

                        if grep -q "clover-maven-plugin" "$temp_file"; then
                            mv "$temp_file" "$root_pom"
                            log_info "已自动创建 build/plugins 结构并添加 OpenClover"
                        else
                            rm "$temp_file"
                            need_manual_config=true
                        fi
                    else
                        need_manual_config=true
                    fi
                fi
            fi

            if "$need_manual_config"; then
                log_error "无法自动添加配置到 POM 文件"
                log_warn "请手动添加以下内容到 pom.xml："
                echo ""
                echo "$clover_plugin"
                echo ""
                log_warn "多模块项目请添加到 <pluginManagement> 中，单模块项目请添加到 <build><plugins> 中"
                return 1
            fi
        fi
    else
        log_error "未找到 pom.xml 文件"
        return 1
    fi

    # 验证配置
    log_step "验证 OpenClover 配置..."
    if mvn clover:setup -q 2>/dev/null; then
        log_info "OpenClover 配置验证成功"
    else
        log_error "OpenClover 配置验证失败，请检查 POM 配置"
        return 1
    fi

    # 清理历史数据
    log_step "清理历史覆盖率数据..."
    find . -name "clover.db*" -delete 2>/dev/null || true
    log_info "配置完成"
}

# ==============================================================================
# run 子命令：运行覆盖率测试
# ==============================================================================
cmd_run() {
    local test_class="$1"

    if [ -z "$test_class" ]; then
        log_error "请指定测试类名"
        echo "用法: bash run.sh run <TestClassName>"
        return 1
    fi

    cd "$PROJECT_ROOT"

    # 检测测试类是否使用 @SpringBootTest（集成测试）
    log_step "检测测试类类型..."
    local test_file=$(find . -name "${test_class}.java" -path "*/src/test/java/*" -type f 2>/dev/null | head -1)

    if [ -n "$test_file" ]; then
        log_info "找到测试类文件: $test_file"

        # 检查是否包含 @SpringBootTest 注解
        if grep -q '@SpringBootTest' "$test_file"; then
            echo ""
            log_error "❌ 不支持运行集成测试！"
            echo ""
            echo "检测到测试类 ${test_class} 使用了 @SpringBootTest 注解。"
            echo ""
            echo "OpenClover 的字节码插桩会导致 Spring 容器加载失败，因此不支持集成测试。"
            echo ""
            log_warn "解决方案："
            echo "  1. 为被测代码创建纯单元测试类（推荐）"
            echo "  2. 使用 @ExtendWith(MockitoExtension.class) 替代 @SpringBootTest"
            echo "  3. 使用 @Mock 和 @InjectMocks 模拟依赖"
            echo ""
            log_warn "示例："
            echo ""
            echo "  ❌ 不支持的集成测试:"
            echo "     @SpringBootTest(classes = Application.class)"
            echo "     public class MyServiceTest { ... }"
            echo ""
            echo "  ✅ 推荐的纯单元测试:"
            echo "     @ExtendWith(MockitoExtension.class)"
            echo "     public class MyServiceUnitMockTest {"
            echo "         @Mock"
            echo "         private DependencyService dependencyService;"
            echo "         @InjectMocks"
            echo "         private MyService myService;"
            echo "         // ..."
            echo "     }"
            echo ""
            return 1
        else
            log_info "✓ 检测通过：${test_class} 是纯单元测试"
        fi
    else
        log_warn "未找到测试类源文件，将尝试运行测试（可能失败）"
    fi

    echo ""

    # 自动检测并配置 OpenClover（如果需要）
    ensure_clover_configured || return 1

    # 自动检测是否为多模块项目
    if [ -z "$AGGREGATE" ]; then
        local pom_count=$(find . -name "pom.xml" -type f 2>/dev/null | wc -l | tr -d ' ')
        if [ "$pom_count" -gt 1 ]; then
            AGGREGATE=true
            log_info "检测到多模块项目，自动启用聚合报告模式"
        else
            AGGREGATE=false
        fi
    fi

    # 确保只运行 MockTest 类
    if [[ ! "$test_class" == *MockTest* ]]; then
        log_warn "建议使用 MockTest 类进行覆盖率测试"
        log_info "测试类: $test_class"
    fi

    echo ""
    log_info "========== 覆盖率测试配置 =========="
    log_info "测试类:      ${test_class}"
    log_info "Profile:     ${PROFILE}"
    log_info "聚合报告:    ${AGGREGATE}"
    log_info "===================================="
    echo ""

    # 检测 starter 模块
    local starter_module=""
    if [ -d "./starter" ]; then
        starter_module="starter"
        log_info "检测到 starter 模块，将在该模块中运行测试"
    fi

    # 构建 Maven 命令（不使用 clean，避免清理已编译的配置）
    local mvn_cmd="mvn clover:setup"

    # 如果有 starter 模块，指定在该模块中运行
    if [ -n "$starter_module" ]; then
        mvn_cmd="$mvn_cmd -pl $starter_module test"
    else
        mvn_cmd="$mvn_cmd test"
    fi

    mvn_cmd="$mvn_cmd clover:clover"
    mvn_cmd="$mvn_cmd -Dtest=${test_class}"
    mvn_cmd="$mvn_cmd -Dspring.profiles.active=${PROFILE}"
    mvn_cmd="$mvn_cmd -DfailIfNoTests=false"
    mvn_cmd="$mvn_cmd -B -q"  # 批处理模式 + 安静模式，减少日志输出

    # Dubbo 优化参数 - 使用 argLine 传递 JVM 参数（兼容 Clover）
    local dubbo_args="-Ddubbo.provider.group=local-test"
    dubbo_args="$dubbo_args -Ddubbo.registry.register=false"
    dubbo_args="$dubbo_args -Ddubbo.registry.subscribe=false"
    dubbo_args="$dubbo_args -Ddubbo.consumer.lazy=true"
    dubbo_args="$dubbo_args -Ddubbo.consumer.check=false"
    dubbo_args="$dubbo_args -Ddubbo.registry.check=false"

    mvn_cmd="$mvn_cmd -DargLine=\"$dubbo_args\""

    log_step "执行命令:"
    echo "  mvn clean clover:setup test clover:clover -Dtest=${test_class} ..."
    echo ""

    log_step "开始运行覆盖率测试（安静模式，仅显示关键信息）..."
    eval "$mvn_cmd"

    local exit_code=$?
    if [ $exit_code -eq 0 ]; then
        log_info "覆盖率测试完成"

        # 如果需要聚合报告
        if "$AGGREGATE"; then
            log_step "生成聚合报告..."
            mvn clover:aggregate -B -q 2>/dev/null
            log_info "聚合报告生成完成"
        fi

        echo ""
        log_step "覆盖率报告摘要:"
        echo ""
        # 自动展示覆盖率结果（静默模式）
        cmd_summary true
    else
        log_error "覆盖率测试失败，退出码: $exit_code"
        return $exit_code
    fi
}

# ==============================================================================
# summary 子命令：输出覆盖率摘要
# 参数: $1 - 是否静默模式 (true/false)，静默模式不显示"解析覆盖率报告"等日志
# ==============================================================================
cmd_summary() {
    local silent_mode="${1:-false}"
    cd "$PROJECT_ROOT"

    # 自动检测是否为多模块项目（与 run 命令保持一致）
    if [ -z "$AGGREGATE" ]; then
        local pom_count=$(find . -name "pom.xml" -type f 2>/dev/null | wc -l | tr -d ' ')
        if [ "$pom_count" -gt 1 ]; then
            AGGREGATE=true
        else
            AGGREGATE=false
        fi
    fi

    # 查找 clover.xml 报告（优先查找聚合报告）
    local clover_xml=""

    if "$AGGREGATE"; then
        clover_xml=$(find . -path "*/clover-aggregate/clover.xml" -type f 2>/dev/null | head -1)
    fi

    if [ -z "$clover_xml" ]; then
        clover_xml=$(find . -path "*/site/clover/clover.xml" -type f 2>/dev/null | head -1)
    fi

    if [ -z "$clover_xml" ]; then
        log_error "未找到覆盖率报告，请先运行 'run.sh run' 命令"
        return 1
    fi

    if [ "$silent_mode" != "true" ]; then
        log_info "解析覆盖率报告: $clover_xml"
        echo ""
    fi

    # 使用 xmllint 解析 XML（更可靠的方式）
    # 提取项目级别的覆盖率数据
    local statements=$(xmllint --xpath '//project/metrics/@statements' "$clover_xml" 2>/dev/null | grep -o '[0-9]*' | tr -d '\n')
    local covered_statements=$(xmllint --xpath '//project/metrics/@coveredstatements' "$clover_xml" 2>/dev/null | grep -o '[0-9]*' | tr -d '\n')
    local conditionals=$(xmllint --xpath '//project/metrics/@conditionals' "$clover_xml" 2>/dev/null | grep -o '[0-9]*' | tr -d '\n')
    local covered_conditionals=$(xmllint --xpath '//project/metrics/@coveredconditionals' "$clover_xml" 2>/dev/null | grep -o '[0-9]*' | tr -d '\n')
    local methods=$(xmllint --xpath '//project/metrics/@methods' "$clover_xml" 2>/dev/null | grep -o '[0-9]*' | tr -d '\n')
    local covered_methods=$(xmllint --xpath '//project/metrics/@coveredmethods' "$clover_xml" 2>/dev/null | grep -o '[0-9]*' | tr -d '\n')

    if [ -z "$statements" ]; then
        log_error "无法解析覆盖率数据"
        return 1
    fi

    # 计算百分比
    local line_coverage=0
    local branch_coverage=0
    local method_coverage=0

    if [ -n "$statements" ] && [ "$statements" -gt 0 ]; then
        line_coverage=$(echo "scale=2; $covered_statements * 100 / $statements" | bc)
    fi

    if [ -n "$conditionals" ] && [ "$conditionals" -gt 0 ]; then
        branch_coverage=$(echo "scale=2; $covered_conditionals * 100 / $conditionals" | bc)
    fi

    if [ -n "$methods" ] && [ "$methods" -gt 0 ]; then
        method_coverage=$(echo "scale=2; $covered_methods * 100 / $methods" | bc)
    fi

    # 检查是否达标
    local line_ok="false"
    local branch_ok="false"
    local method_ok="false"

    if [ "$(echo "$line_coverage >= 80" | bc)" -eq 1 ]; then
        line_ok="true"
    fi
    if [ "$(echo "$branch_coverage >= 70" | bc)" -eq 1 ]; then
        branch_ok="true"
    fi
    if [ "$(echo "$method_coverage >= 90" | bc)" -eq 1 ]; then
        method_ok="true"
    fi

    # 人类可读的摘要（带颜色）
    echo -e "${CYAN}┌─────────────────────────────────────────────┐${NC}"
    echo -e "${CYAN}│${NC}  覆盖率摘要                                 ${CYAN}│${NC}"
    echo -e "${CYAN}├─────────────────────────────────────────────┤${NC}"

    # 行覆盖率
    if [ "$line_ok" = "true" ]; then
        echo -e "${CYAN}│${NC}  行覆盖率:    ${GREEN}${line_coverage}%${NC} ✓ (目标: 80%)     ${CYAN}│${NC}"
    else
        echo -e "${CYAN}│${NC}  行覆盖率:    ${RED}${line_coverage}%${NC} ✗ (目标: 80%)     ${CYAN}│${NC}"
    fi

    # 分支覆盖率
    if [ "$branch_ok" = "true" ]; then
        echo -e "${CYAN}│${NC}  分支覆盖率:  ${GREEN}${branch_coverage}%${NC} ✓ (目标: 70%)     ${CYAN}│${NC}"
    else
        echo -e "${CYAN}│${NC}  分支覆盖率:  ${RED}${branch_coverage}%${NC} ✗ (目标: 70%)     ${CYAN}│${NC}"
    fi

    # 方法覆盖率
    if [ "$method_ok" = "true" ]; then
        echo -e "${CYAN}│${NC}  方法覆盖率:  ${GREEN}${method_coverage}%${NC} ✓ (目标: 90%)     ${CYAN}│${NC}"
    else
        echo -e "${CYAN}│${NC}  方法覆盖率:  ${RED}${method_coverage}%${NC} ✗ (目标: 90%)     ${CYAN}│${NC}"
    fi

    echo -e "${CYAN}├─────────────────────────────────────────────┤${NC}"
    echo -e "${CYAN}│${NC}  详细数据                                   ${CYAN}│${NC}"
    echo -e "${CYAN}│${NC}    语句: ${covered_statements:-0}/${statements:-0}                           ${CYAN}│${NC}"
    echo -e "${CYAN}│${NC}    分支: ${covered_conditionals:-0}/${conditionals:-0}                           ${CYAN}│${NC}"
    echo -e "${CYAN}│${NC}    方法: ${covered_methods:-0}/${methods:-0}                           ${CYAN}│${NC}"
    echo -e "${CYAN}└─────────────────────────────────────────────┘${NC}"
    echo ""

    # 输出 JSON 格式（供 AI 解析，紧凑格式）
    echo "{\"project\":{\"line_coverage\":${line_coverage},\"branch_coverage\":${branch_coverage},\"method_coverage\":${method_coverage},\"statements\":{\"total\":${statements:-0},\"covered\":${covered_statements:-0}},\"conditionals\":{\"total\":${conditionals:-0},\"covered\":${covered_conditionals:-0}},\"methods\":{\"total\":${methods:-0},\"covered\":${covered_methods:-0}}},\"targets\":{\"line\":80,\"branch\":70,\"method\":90},\"status\":{\"line_ok\":${line_ok},\"branch_ok\":${branch_ok},\"method_ok\":${method_ok}},\"report_path\":\"$clover_xml\"}"

    # 如果指定了目标类，尝试提取该类的覆盖率
    if [ -n "$TARGET_CLASS" ]; then
        echo ""
        log_info "查找类 '$TARGET_CLASS' 的覆盖率..."

        local class_metrics=$(grep -A1 "name=\"$TARGET_CLASS\"" "$clover_xml" | grep -o '<metrics[^>]*>' | head -1)

        if [ -n "$class_metrics" ]; then
            local c_statements=$(echo "$class_metrics" | grep -o 'statements="[0-9]*"' | grep -o '[0-9]*')
            local c_covered=$(echo "$class_metrics" | grep -o 'coveredstatements="[0-9]*"' | grep -o '[0-9]*')

            if [ -n "$c_statements" ] && [ "$c_statements" -gt 0 ]; then
                local c_coverage=$(echo "scale=2; $c_covered * 100 / $c_statements" | bc)
                echo ""
                echo "{"
                echo "  \"class\": \"$TARGET_CLASS\","
                echo "  \"line_coverage\": ${c_coverage},"
                echo "  \"statements\": { \"total\": ${c_statements}, \"covered\": ${c_covered} }"
                echo "}"
            fi
        else
            log_warn "未找到类 '$TARGET_CLASS' 的覆盖率数据"
        fi
    fi
}

# ==============================================================================
# open 子命令：打开 HTML 报告
# ==============================================================================
cmd_open() {
    cd "$PROJECT_ROOT"

    # 自动检测是否为多模块项目（与 run 命令保持一致）
    if [ -z "$AGGREGATE" ]; then
        local pom_count=$(find . -name "pom.xml" -type f 2>/dev/null | wc -l | tr -d ' ')
        if [ "$pom_count" -gt 1 ]; then
            AGGREGATE=true
        else
            AGGREGATE=false
        fi
    fi

    local report_path=""

    if "$AGGREGATE"; then
        report_path=$(find . -path "*/clover-aggregate/index.html" -type f 2>/dev/null | head -1)
    fi

    if [ -z "$report_path" ]; then
        report_path=$(find . -path "*/site/clover/index.html" -type f 2>/dev/null | head -1)
    fi

    if [ -z "$report_path" ]; then
        log_error "未找到 HTML 覆盖率报告"
        log_info "请先运行 'run.sh run' 命令生成报告"
        return 1
    fi

    log_info "打开覆盖率报告: $report_path"

    # 根据操作系统选择打开命令
    if [[ "$OSTYPE" == "darwin"* ]]; then
        open "$report_path"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        xdg-open "$report_path"
    elif [[ "$OSTYPE" == "msys" ]] || [[ "$OSTYPE" == "cygwin" ]]; then
        start "$report_path"
    else
        log_warn "无法自动打开，请手动打开: $report_path"
    fi
}

# ==============================================================================
# 主入口
# ==============================================================================
main() {
    local command=""
    local test_class=""

    # 解析命令和参数
    while [[ $# -gt 0 ]]; do
        case $1 in
            setup|run|summary|open)
                command="$1"
                shift
                ;;
            -p|--profile)
                PROFILE="$2"
                shift 2
                ;;
            -a|--aggregate)
                AGGREGATE=true
                shift
                ;;
            -t|--target)
                TARGET_CLASS="$2"
                shift 2
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            -*)
                log_error "未知参数: $1"
                show_help
                exit 1
                ;;
            *)
                # 位置参数作为测试类名
                if [ -z "$test_class" ]; then
                    test_class="$1"
                fi
                shift
                ;;
        esac
    done

    # 验证命令
    if [ -z "$command" ]; then
        log_error "请指定子命令"
        show_help
        exit 1
    fi

    # 执行对应命令
    case $command in
        setup)
            cmd_setup
            ;;
        run)
            cmd_run "$test_class"
            ;;
        summary)
            cmd_summary
            ;;
        open)
            cmd_open
            ;;
        *)
            log_error "未知命令: $command"
            show_help
            exit 1
            ;;
    esac
}

main "$@"
