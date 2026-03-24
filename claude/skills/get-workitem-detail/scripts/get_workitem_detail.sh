#!/usr/bin/env bash

####################################################################################
# 云效工作项详情获取脚本
#
# 功能：从云效工作项链接获取详情并提取TraceID
# 用法：./get_workitem_detail.sh <workitem_url_or_workitem_id>
####################################################################################

set -euo pipefail

# 固定配置
ORGANIZATION_ID="6189f099041d450d2c253abc"
API_DOMAIN="openapi-rdc.aliyuncs.com"
YUNXIAO_TOKEN="${YUNXIAO_TOKEN:-pt-JBr8HyP7Wclma2kqV8SIcngC_91869073-5d01-4fde-8bf5-5533e246c3f6}"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 日志函数（输出到stderr，避免污染JSON输出）
info() {
    echo -e "${GREEN}[INFO]${NC} $*" >&2
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $*" >&2
}

error() {
    echo -e "${RED}[ERROR]${NC} $*" >&2
}

# 显示帮助信息
show_help() {
    cat >&2 <<EOF
云效工作项详情获取工具

用法:
    $0 <workitem_url_or_workitem_id>

参数:
    workitem_url_or_workitem_id   云效工作项链接或workitemId

示例:
    $0 "https://devops.aliyun.com/projex/project/xxx/bug#...&openWorkitemIdentifier=16c2bd4b37c1bc685fcd81f483"
    $0 16c2bd4b37c1bc685fcd81f483

输出:
    JSON格式的工作项详情，包含id、subject、description、traceId等字段
EOF
    exit 1
}

# 解析URL或WorkitemId
parse_input() {
    local input="$1"
    local workitem_id=""

    # 如果是URL，提取workitemId
    if [[ "$input" =~ openWorkitemIdentifier=([a-zA-Z0-9]+) ]]; then
        workitem_id="${BASH_REMATCH[1]}"
        info "从URL提取workitemId: $workitem_id"
    # 如果是十六进制字符串（16-32位），直接使用
    elif [[ "$input" =~ ^[a-fA-F0-9]{16,32}$ ]]; then
        workitem_id="$input"
        info "使用workitemId: $workitem_id"
    else
        error "无法解析输入，请提供有效的bug链接或workitemId"
        error "URL格式: https://devops.aliyun.com/projex/project/.../bug#...&openWorkitemIdentifier=xxx"
        error "WorkitemId格式: 十六进制字符串（16-32位）"
        exit 1
    fi

    echo "$workitem_id"
}

# 调用云效API获取工作项详情
get_workitem_detail() {
    local workitem_id="$1"
    local api_url="https://${API_DOMAIN}/oapi/v1/projex/organizations/${ORGANIZATION_ID}/workitems/${workitem_id}"

    info "调用云效API: $api_url"

    local response
    response=$(curl -s -w "\n%{http_code}" \
        -X GET "$api_url" \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}" \
        -H "Content-Type: application/json")

    local http_code=$(echo "$response" | tail -n 1)
    local body=$(echo "$response" | sed '$d')

    if [[ "$http_code" != "200" ]]; then
        error "API调用失败，HTTP状态码: $http_code"
        error "响应内容: $body"
        exit 1
    fi

    echo "$body"
}

# 去除HTML标签，提取纯文本
strip_html() {
    local html="$1"
    # 使用sed去除所有HTML标签
    echo "$html" | sed 's/<[^>]*>//g' | sed 's/&nbsp;/ /g' | sed 's/&lt;/</g' | sed 's/&gt;/>/g' | sed 's/&amp;/\&/g'
}

# 提取TraceID（多策略）
extract_trace_id() {
    local text="$1"
    local trace_id=""

    # 策略1：正则匹配32位十六进制（最常见）
    trace_id=$(echo "$text" | grep -oE '\b[a-f0-9]{32}\b' | head -1 || true)

    # 策略2：关键词匹配（作为备选）
    if [ -z "$trace_id" ]; then
        trace_id=$(echo "$text" | grep -oEi 'trace[_-]?id[：:\s]*([a-f0-9]{16,32})' | grep -oE '[a-f0-9]{16,32}' | head -1 || true)
    fi

    echo "$trace_id"
}

# 主函数
main() {
    # 检查参数
    if [ $# -lt 1 ]; then
        error "缺少参数"
        show_help
    fi

    local input="$1"

    # 解析输入
    local workitem_id
    workitem_id=$(parse_input "$input")

    # 获取工作项详情
    info "获取工作项详情..."
    local raw_json
    raw_json=$(get_workitem_detail "$workitem_id")

    # 提取基本字段
    local id=$(echo "$raw_json" | jq -r '.id // ""')
    local serial_number=$(echo "$raw_json" | jq -r '.serialNumber // ""')
    local subject=$(echo "$raw_json" | jq -r '.subject // ""')
    local category_id=$(echo "$raw_json" | jq -r '.categoryId // ""')
    local workitem_type=$(echo "$raw_json" | jq -r '.workitemType.name // ""')
    local status=$(echo "$raw_json" | jq -r '.status.name // ""')
    local assigned_to=$(echo "$raw_json" | jq -r '.assignedTo.name // ""')
    local verifier=$(echo "$raw_json" | jq -r '.verifier.name // ""')
    local creator=$(echo "$raw_json" | jq -r '.creator.name // ""')
    local modifier=$(echo "$raw_json" | jq -r '.modifier.name // ""')
    
    # 提取时间字段（转换为可读格式）
    local gmt_create=$(echo "$raw_json" | jq -r '.gmtCreate // ""')
    local gmt_modified=$(echo "$raw_json" | jq -r '.gmtModified // ""')
    local create_time=""
    local modified_time=""
    if [ -n "$gmt_create" ] && [ "$gmt_create" != "null" ]; then
        create_time=$(date -r $((gmt_create / 1000)) '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "")
    fi
    if [ -n "$gmt_modified" ] && [ "$gmt_modified" != "null" ]; then
        modified_time=$(date -r $((gmt_modified / 1000)) '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "")
    fi
    
    # 提取标签（拼接成逗号分隔的字符串）
    local labels=$(echo "$raw_json" | jq -r '[.labels[]?.name] | join(", ")' 2>/dev/null || echo "")
    
    # 提取迭代信息
    local sprint=$(echo "$raw_json" | jq -r '.sprint.name // ""')

    # 提取自定义字段
    local priority=$(echo "$raw_json" | jq -r '.customFieldValues[] | select(.fieldName == "优先级") | .values[0].displayValue // ""')
    local severity=$(echo "$raw_json" | jq -r '.customFieldValues[] | select(.fieldName == "严重程度") | .values[0].displayValue // ""')

    # 解析description JSON并提取HTML文本
    # description 字段是一个 JSON 字符串，需要先解析
    local description_str=$(echo "$raw_json" | jq -r '.description // ""')
    local html_value=""
    if [ -n "$description_str" ]; then
        html_value=$(echo "$description_str" | jq -r '.htmlValue // ""' 2>/dev/null || echo "")
    fi
    local description_text=$(strip_html "$html_value")

    # 提取TraceID（从描述和标题）- 静默处理，不强制要求
    local trace_id=$(extract_trace_id "$description_text")
    if [ -z "$trace_id" ]; then
        trace_id=$(extract_trace_id "$subject")
    fi

    # 仅在找到时输出日志，未找到时不警告（因为并非所有工作项都需要TraceID）
    if [ -n "$trace_id" ]; then
        info "找到TraceID: $trace_id"
    fi

    # 构造工作项 URL
    local workitem_url="https://devops.aliyun.com/projex/project/a41d2acc436b9755f11b79d3d4/bug#openWorkitemIdentifier=${id}"

    # 输出JSON结果（到stdout）
    jq -n \
        --arg id "$id" \
        --arg serialNumber "$serial_number" \
        --arg subject "$subject" \
        --arg categoryId "$category_id" \
        --arg workitemType "$workitem_type" \
        --arg description "$description_text" \
        --arg status "$status" \
        --arg assignedTo "$assigned_to" \
        --arg verifier "$verifier" \
        --arg creator "$creator" \
        --arg modifier "$modifier" \
        --arg createTime "$create_time" \
        --arg modifiedTime "$modified_time" \
        --arg labels "$labels" \
        --arg sprint "$sprint" \
        --arg priority "$priority" \
        --arg severity "$severity" \
        --arg traceId "$trace_id" \
        --arg url "$workitem_url" \
        '{
            id: $id,
            serialNumber: $serialNumber,
            subject: $subject,
            categoryId: $categoryId,
            workitemType: $workitemType,
            description: $description,
            status: $status,
            assignedTo: $assignedTo,
            verifier: $verifier,
            creator: $creator,
            modifier: $modifier,
            createTime: $createTime,
            modifiedTime: $modifiedTime,
            labels: $labels,
            sprint: $sprint,
            priority: $priority,
            severity: $severity,
            traceId: $traceId,
            url: $url
        }'

    info "✅ 工作项详情获取成功"
}

# 执行主函数
main "$@"
