#!/bin/bash
# ==============================================================================
# JUnit4 到 JUnit5 自动化迁移脚本
# 用法: ./migrate.sh [options]
#
# 选项:
#   --deps-only                 仅更新Maven依赖，不修改代码
#   --code-only                 仅迁移测试代码，不修改依赖
#   --verify                    迁移后运行测试验证
#   --test-class <class>        指定测试类（配合 --verify 使用）
#   --dry-run                   预览模式，不实际修改文件
#   -h, --help                  显示帮助信息
# ==============================================================================

set -e

# 默认参数
DEPS_ONLY=false
CODE_ONLY=false
VERIFY=false
DRY_RUN=false
TEST_CLASS=""

# 脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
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

log_success() {
    echo -e "${GREEN}${BOLD}[SUCCESS]${NC} $1"
}

# ==============================================================================
# 项目根目录检测
# ==============================================================================
find_project_root() {
    local current_dir="$(pwd)"
    while [[ "$current_dir" != "/" ]]; do
        if [[ -f "$current_dir/pom.xml" ]]; then
            echo "$current_dir"
            return 0
        fi
        current_dir=$(dirname "$current_dir")
    done
    echo "$(pwd)"
    return 1
}

# ==============================================================================
# 依赖迁移
# ==============================================================================
migrate_dependencies() {
    local pom_file="$1"

    log_step "开始依赖迁移..."

    # 备份 pom.xml
    if [[ "$DRY_RUN" == false ]]; then
        cp "$pom_file" "${pom_file}.backup"
        log_info "已备份 pom.xml -> pom.xml.backup"
    else
        log_info "[DRY-RUN] 将备份 pom.xml -> pom.xml.backup"
    fi

    # 移除 JUnit4 依赖
    log_info "移除 JUnit4 依赖..."
    if [[ "$DRY_RUN" == false ]]; then
        # 移除 junit:junit
        awk '
        /<dependency>/ { in_dep=1; dep="" }
        in_dep { dep = dep $0 "\n" }
        /<\/dependency>/ {
            in_dep=0
            if (dep !~ /<groupId>junit<\/groupId>/) {
                printf "%s", dep
            }
            dep=""
        }
        !in_dep && !/<dependency>/ { print }
        ' "$pom_file" > "${pom_file}.tmp" && mv "${pom_file}.tmp" "$pom_file"

        # 移除 junit-vintage-engine
        awk '
        /<dependency>/ { in_dep=1; dep="" }
        in_dep { dep = dep $0 "\n" }
        /<\/dependency>/ {
            in_dep=0
            if (dep !~ /<artifactId>junit-vintage-engine<\/artifactId>/) {
                printf "%s", dep
            }
            dep=""
        }
        !in_dep && !/<dependency>/ { print }
        ' "$pom_file" > "${pom_file}.tmp" && mv "${pom_file}.tmp" "$pom_file"
    else
        log_info "[DRY-RUN] 将移除 junit:junit 和 junit-vintage-engine"
    fi

    # 检查是否为 Spring Boot 项目
    local is_spring_boot=false
    if grep -q "spring-boot-starter-parent" "$pom_file" || grep -q "spring-boot-dependencies" "$pom_file"; then
        is_spring_boot=true
        log_info "检测到 Spring Boot 项目"
    fi

    # 添加 JUnit5 依赖
    log_info "添加 JUnit5 依赖..."

    if [[ "$is_spring_boot" == true ]]; then
        # Spring Boot 项目：使用 spring-boot-starter-test
        if ! grep -q "spring-boot-starter-test" "$pom_file"; then
            log_info "  添加 spring-boot-starter-test（包含 junit-jupiter-engine）"
            if [[ "$DRY_RUN" == false ]]; then
                awk '/<dependencies>/ && !added {
                    print
                    print "        <dependency>"
                    print "            <groupId>org.springframework.boot</groupId>"
                    print "            <artifactId>spring-boot-starter-test</artifactId>"
                    print "            <scope>test</scope>"
                    print "            <exclusions>"
                    print "                <exclusion>"
                    print "                    <groupId>org.junit.vintage</groupId>"
                    print "                    <artifactId>junit-vintage-engine</artifactId>"
                    print "                </exclusion>"
                    print "            </exclusions>"
                    print "        </dependency>"
                    added=1
                    next
                }
                {print}' "$pom_file" > "${pom_file}.tmp" && mv "${pom_file}.tmp" "$pom_file"
            else
                log_info "[DRY-RUN] 将添加 spring-boot-starter-test"
            fi
        else
            log_info "  ✅ spring-boot-starter-test 已存在"
            # 检查是否排除了 vintage
            if ! grep -A10 "spring-boot-starter-test" "$pom_file" | grep -q "junit-vintage-engine"; then
                log_warn "  建议在 spring-boot-starter-test 中排除 junit-vintage-engine"
            fi
        fi
    else
        # 非 Spring Boot 项目：手动添加 JUnit5 依赖
        if ! grep -q "junit-jupiter-api" "$pom_file"; then
            log_info "  添加 junit-jupiter-api"
            if [[ "$DRY_RUN" == false ]]; then
                awk '/<dependencies>/ && !added_api {
                    print
                    print "        <dependency>"
                    print "            <groupId>org.junit.jupiter</groupId>"
                    print "            <artifactId>junit-jupiter-api</artifactId>"
                    print "            <version>5.9.3</version>"
                    print "            <scope>test</scope>"
                    print "        </dependency>"
                    added_api=1
                    next
                }
                {print}' "$pom_file" > "${pom_file}.tmp" && mv "${pom_file}.tmp" "$pom_file"
            else
                log_info "[DRY-RUN] 将添加 junit-jupiter-api"
            fi
        else
            log_info "  ✅ junit-jupiter-api 已存在"
        fi

        # 🔥 关键：添加 junit-jupiter-engine
        if ! grep -q "junit-jupiter-engine" "$pom_file"; then
            log_info "  🔥 添加 junit-jupiter-engine（关键依赖！）"
            if [[ "$DRY_RUN" == false ]]; then
                awk '/<dependencies>/ && !added_engine {
                    print
                    print "        <dependency>"
                    print "            <groupId>org.junit.jupiter</groupId>"
                    print "            <artifactId>junit-jupiter-engine</artifactId>"
                    print "            <version>5.9.3</version>"
                    print "            <scope>test</scope>"
                    print "        </dependency>"
                    added_engine=1
                    next
                }
                {print}' "$pom_file" > "${pom_file}.tmp" && mv "${pom_file}.tmp" "$pom_file"
            else
                log_info "[DRY-RUN] 将添加 junit-jupiter-engine"
            fi
        else
            log_info "  ✅ junit-jupiter-engine 已存在"
        fi
    fi

    # 更新 Surefire 插件版本
    log_info "更新 maven-surefire-plugin..."
    if grep -q "maven-surefire-plugin" "$pom_file"; then
        if [[ "$DRY_RUN" == false ]]; then
            # 更新到 2.22.2
            sed -i.bak 's/<version>2\.[0-9]*\.[0-9]*<\/version>/<version>2.22.2<\/version>/g' "$pom_file"
            rm -f "${pom_file}.bak"
            log_info "  ✅ 已更新到 2.22.2（支持 JUnit5）"
        else
            log_info "[DRY-RUN] 将更新 Surefire 到 2.22.2"
        fi
    else
        log_warn "  未找到 maven-surefire-plugin，建议添加"
    fi

    log_success "依赖迁移完成"

    # 验证依赖
    echo ""
    log_step "依赖验证："
    echo "  1. junit-jupiter-api: $(grep -q "junit-jupiter-api" "$pom_file" && echo "✅" || echo "❌")"
    echo "  2. junit-jupiter-engine: $(grep -q "junit-jupiter-engine\\|spring-boot-starter-test" "$pom_file" && echo "✅" || echo "❌")"
    echo "  3. maven-surefire-plugin >= 2.22.2: $(grep -A2 "maven-surefire-plugin" "$pom_file" | grep -q "2\\.22\\|2\\.2[3-9]\\|3\\." && echo "✅" || echo "⚠️")"
    echo ""
}

# ==============================================================================
# 代码迁移
# ==============================================================================
migrate_code() {
    local project_root="$1"

    log_step "开始代码迁移..."

    # 查找所有需要迁移的测试文件
    local test_files=$(find "$project_root" -name "*.java" -type f ! -path "*/target/*" -exec grep -l "import org.junit.Test" {} \; 2>/dev/null || true)

    if [[ -z "$test_files" ]]; then
        log_warn "未找到需要迁移的测试文件"
        return 0
    fi

    local file_count=0
    for file in $test_files; do
        log_info "迁移文件: $file"
        ((file_count++))

        if [[ "$DRY_RUN" == true ]]; then
            log_info "[DRY-RUN] 将迁移此文件"
            continue
        fi

        # 1. 替换 import 语句
        sed -i.tmp 's/import org\.junit\.Test;/import org.junit.jupiter.api.Test;/g' "$file"
        sed -i.tmp 's/import org\.junit\.Before;/import org.junit.jupiter.api.BeforeEach;/g' "$file"
        sed -i.tmp 's/import org\.junit\.After;/import org.junit.jupiter.api.AfterEach;/g' "$file"
        sed -i.tmp 's/import org\.junit\.BeforeClass;/import org.junit.jupiter.api.BeforeAll;/g' "$file"
        sed -i.tmp 's/import org\.junit\.AfterClass;/import org.junit.jupiter.api.AfterAll;/g' "$file"
        sed -i.tmp 's/import org\.junit\.Ignore;/import org.junit.jupiter.api.Disabled;/g' "$file"
        sed -i.tmp 's/import org\.junit\.Assert;/import org.junit.jupiter.api.Assertions;/g' "$file"

        # 2. 替换注解
        sed -i.tmp 's/@Before\([^A-Za-z]\)/@BeforeEach\1/g' "$file"
        sed -i.tmp 's/@After\([^A-Za-z]\)/@AfterEach\1/g' "$file"
        sed -i.tmp 's/@BeforeClass/@BeforeAll/g' "$file"
        sed -i.tmp 's/@AfterClass/@AfterAll/g' "$file"
        sed -i.tmp 's/@Ignore/@Disabled/g' "$file"

        # 3. 替换断言方法
        sed -i.tmp 's/Assert\.assertEquals/Assertions.assertEquals/g' "$file"
        sed -i.tmp 's/Assert\.assertTrue/Assertions.assertTrue/g' "$file"
        sed -i.tmp 's/Assert\.assertFalse/Assertions.assertFalse/g' "$file"
        sed -i.tmp 's/Assert\.assertNull/Assertions.assertNull/g' "$file"
        sed -i.tmp 's/Assert\.assertNotNull/Assertions.assertNotNull/g' "$file"
        sed -i.tmp 's/Assert\.assertSame/Assertions.assertSame/g' "$file"
        sed -i.tmp 's/Assert\.assertNotSame/Assertions.assertNotSame/g' "$file"
        sed -i.tmp 's/Assert\.assertThat/Assertions.assertThat/g' "$file"
        sed -i.tmp 's/Assert\.fail/Assertions.fail/g' "$file"

        # 4. 处理 @RunWith 注解
        if grep -q "@RunWith" "$file"; then
            log_warn "  文件包含 @RunWith 注解，正在迁移..."

            # 移除 SpringRunner
            sed -i.tmp 's/@RunWith(SpringRunner\.class)//g' "$file"
            sed -i.tmp 's/import org\.springframework\.test\.context\.junit4\.SpringRunner;//g' "$file"

            # 移除 MockitoJUnitRunner
            sed -i.tmp 's/@RunWith(MockitoJUnitRunner\.class)//g' "$file"
            sed -i.tmp 's/import org\.mockito\.junit\.MockitoJUnitRunner;//g' "$file"

            # 添加 JUnit5 扩展（如果需要）
            if grep -q "SpringBootTest" "$file" && ! grep -q "ExtendWith" "$file"; then
                # 在文件开头添加 import
                sed -i.tmp '1i\
import org.junit.jupiter.api.extension.ExtendWith;\
import org.springframework.test.context.junit.jupiter.SpringExtension;
' "$file"
                # 在 @SpringBootTest 前添加 @ExtendWith
                sed -i.tmp 's/@SpringBootTest/@ExtendWith(SpringExtension.class)\n@SpringBootTest/g' "$file"
            fi
        fi

        # 清理临时文件
        rm -f "${file}.tmp"
    done

    log_success "代码迁移完成（迁移了 $file_count 个文件）"
    echo ""
}

# ==============================================================================
# 验证测试
# ==============================================================================
verify_tests() {
    local test_class="$1"

    log_step "验证测试..."

    # 检查 mvn-tester 是否存在
    local mvn_tester="$HOME/.claude/skills/mvn-tester/mvn-tester.sh"
    if [[ ! -f "$mvn_tester" ]]; then
        log_error "未找到 mvn-tester 工具: $mvn_tester"
        log_info "请先安装 mvn-tester skill"
        return 1
    fi

    if [[ -n "$test_class" ]]; then
        log_info "运行测试类: $test_class"
        bash "$mvn_tester" "$test_class"
    else
        log_warn "未指定测试类，跳过验证"
        log_info "可以使用 --test-class 参数指定测试类"
    fi
}

# ==============================================================================
# 显示帮助
# ==============================================================================
show_help() {
    cat <<'EOF'
JUnit4 到 JUnit5 自动化迁移脚本

用法: migrate.sh [options]

选项:
  --deps-only                 仅更新Maven依赖，不修改代码
  --code-only                 仅迁移测试代码，不修改依赖
  --verify                    迁移后运行测试验证
  --test-class <class>        指定测试类（配合 --verify 使用）
  --dry-run                   预览模式，不实际修改文件
  -h, --help                  显示帮助信息

示例:
  migrate.sh                                    # 完整迁移流程
  migrate.sh --deps-only                        # 仅迁移依赖
  migrate.sh --code-only                        # 仅迁移代码
  migrate.sh --verify --test-class UserServiceTest  # 迁移并验证
  migrate.sh --dry-run                          # 预览模式

特性:
  - 自动检测 Spring Boot 项目
  - 确保 junit-jupiter-engine 存在（解决 Tests run: 0 问题）
  - 批量替换注解和导入语句
  - 自动处理 @RunWith 迁移
  - 更新 Surefire 插件版本

EOF
}

# ==============================================================================
# 解析命令行参数
# ==============================================================================
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --deps-only)
                DEPS_ONLY=true
                shift
                ;;
            --code-only)
                CODE_ONLY=true
                shift
                ;;
            --verify)
                VERIFY=true
                shift
                ;;
            --test-class)
                TEST_CLASS="$2"
                shift 2
                ;;
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            *)
                log_error "未知参数: $1"
                show_help
                exit 1
                ;;
        esac
    done

    # 验证参数冲突
    if [[ "$DEPS_ONLY" == true && "$CODE_ONLY" == true ]]; then
        log_error "不能同时使用 --deps-only 和 --code-only"
        exit 1
    fi
}

# ==============================================================================
# 主逻辑
# ==============================================================================
main() {
    parse_args "$@"

    # 查找项目根目录
    PROJECT_ROOT=$(find_project_root)
    if [[ ! -f "$PROJECT_ROOT/pom.xml" ]]; then
        log_error "未找到 pom.xml，请在 Maven 项目目录下执行此命令"
        log_info "当前目录: $(pwd)"
        exit 1
    fi

    log_info "项目根目录: $PROJECT_ROOT"
    cd "$PROJECT_ROOT"

    echo ""
    log_info "========== JUnit5 迁移工具 =========="
    if [[ "$DRY_RUN" == true ]]; then
        log_warn "预览模式：不会实际修改文件"
    fi
    echo ""

    # 执行迁移
    if [[ "$CODE_ONLY" == false ]]; then
        migrate_dependencies "$PROJECT_ROOT/pom.xml"
    fi

    if [[ "$DEPS_ONLY" == false ]]; then
        migrate_code "$PROJECT_ROOT"
    fi

    # 验证测试
    if [[ "$VERIFY" == true && "$DRY_RUN" == false ]]; then
        echo ""
        verify_tests "$TEST_CLASS"
    fi

    echo ""
    log_success "========== 迁移完成 =========="
    echo ""
    log_info "后续步骤："
    echo "  1. 检查迁移结果: git diff"
    echo "  2. 运行测试验证: bash ~/.claude/skills/mvn-tester/mvn-tester.sh <TestClass>"
    echo "  3. 如有问题，恢复备份: mv pom.xml.backup pom.xml"
    echo ""
}

main "$@"
