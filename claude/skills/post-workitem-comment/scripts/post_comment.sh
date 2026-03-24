#!/usr/bin/env bash

####################################################################################
# 云效工作项评论发表脚本
#
# 功能：向云效工作项发表评论（支持Markdown）
# 用法：./post_comment.sh --file <file> --workitem <workitem_url_or_id>
#       ./post_comment.sh --content "text" --workitem <workitem_url_or_id>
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

# 日志函数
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
云效工作项评论发表工具

用法:
    $0 --file <file_path> --workitem <workitem_url_or_id>
    $0 --content "comment text" --workitem <workitem_url_or_id>

参数:
    --file <path>           评论内容文件（Markdown格式）
    --content <text>        直接指定评论内容
    --workitem <url_or_id>  工作项链接或workitemId

示例:
    $0 --file /tmp/comment.md --workitem 16c2bd4b37c1bc685fcd81f483
    $0 --content "已修复该问题" --workitem "https://devops.aliyun.com/projex/.../bug#...&openWorkitemIdentifier=xxx"

输出:
    评论发表成功的确认信息
EOF
    exit 1
}

# 解析URL或WorkitemId
parse_workitem_input() {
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
        error "无法解析输入，请提供有效的工作项链接或workitemId"
        error "URL格式: https://devops.aliyun.com/projex/project/.../bug#...&openWorkitemIdentifier=xxx"
        error "WorkitemId格式: 十六进制字符串（16-32位）"
        exit 1
    fi

    echo "$workitem_id"
}

# 简单的 Markdown 到 HTML 转换
markdown_to_html() {
    local md="$1"
    local html="$md"
    
    # 转换标题 (# -> <h1>, ## -> <h2>, etc.)
    html=$(echo "$html" | sed -E 's/^### (.+)$/<h3>\1<\/h3>/g')
    html=$(echo "$html" | sed -E 's/^## (.+)$/<h2>\1<\/h2>/g')
    html=$(echo "$html" | sed -E 's/^# (.+)$/<h1>\1<\/h1>/g')
    
    # 转换粗体 (**text** -> <strong>text</strong>)
    html=$(echo "$html" | sed -E 's/\*\*([^*]+)\*\*/<strong>\1<\/strong>/g')
    
    # 转换斜体 (*text* -> <em>text</em>)
    html=$(echo "$html" | sed -E 's/\*([^*]+)\*/<em>\1<\/em>/g')
    
    # 转换列表项 (- item -> <li>item</li>)
    html=$(echo "$html" | sed -E 's/^- (.+)$/<li>\1<\/li>/g')
    
    # 包裹段落 (非标签行 -> <p>...</p>)
    html=$(echo "$html" | sed -E 's/^([^<].+)$/<p>\1<\/p>/g')
    
    # 包裹整个内容
    echo "<article>$html</article>"
}

# 发表评论到云效
post_comment() {
    local workitem_id="$1"
    local content="$2"
    local api_url="https://${API_DOMAIN}/oapi/v1/projex/organizations/${ORGANIZATION_ID}/workitems/${workitem_id}/comments"

    info "调用云效API: $api_url"
    
    # 将 Markdown 转换为 HTML
    local html_content=$(markdown_to_html "$content")

    # 构造JSON请求体 (使用 RICHTEXT 格式)
    local request_body
    request_body=$(jq -n \
        --arg content "$html_content" \
        '{
            content: $content,
            contentType: "RICHTEXT"
        }')

    # 调用API（带重试机制）
    local max_retries=3
    local retry_count=0
    local response=""
    local http_code=""

    while [ $retry_count -lt $max_retries ]; do
        response=$(curl -s -w "\n%{http_code}" \
            -X POST "$api_url" \
            -H "x-yunxiao-token: ${YUNXIAO_TOKEN}" \
            -H "Content-Type: application/json" \
            -d "$request_body")

        http_code=$(echo "$response" | tail -n 1)
        local body=$(echo "$response" | sed '$d')

        if [[ "$http_code" == "200" || "$http_code" == "201" ]]; then
            info "✅ 评论发表成功"
            # 尝试提取评论ID（如果API返回）
            local comment_id=$(echo "$body" | jq -r '.id // "N/A"' 2>/dev/null || echo "N/A")
            echo "评论ID: $comment_id"
            echo "工作项 URL: https://devops.aliyun.com/projex/project/a41d2acc436b9755f11b79d3d4/bug#openWorkitemIdentifier=${workitem_id}"
            return 0
        else
            retry_count=$((retry_count + 1))
            warn "API调用失败（尝试 $retry_count/$max_retries），HTTP状态码: $http_code"
            warn "响应内容: $body"
            if [ $retry_count -lt $max_retries ]; then
                warn "等待2秒后重试..."
                sleep 2
            fi
        fi
    done

    error "❌ 评论发表失败，已重试${max_retries}次"
    error "最后响应: $response"
    exit 1
}

# 主函数
main() {
    local comment_file=""
    local comment_content=""
    local workitem_input=""

    # 解析命令行参数
    while [[ $# -gt 0 ]]; do
        case $1 in
            --file)
                comment_file="$2"
                shift 2
                ;;
            --content)
                comment_content="$2"
                shift 2
                ;;
            --workitem)
                workitem_input="$2"
                shift 2
                ;;
            -h|--help)
                show_help
                ;;
            *)
                error "未知参数: $1"
                show_help
                ;;
        esac
    done

    # 验证参数
    if [ -z "$workitem_input" ]; then
        error "缺少必需参数: --workitem"
        show_help
    fi

    if [ -z "$comment_file" ] && [ -z "$comment_content" ]; then
        error "必须指定 --file 或 --content 之一"
        show_help
    fi

    if [ -n "$comment_file" ] && [ -n "$comment_content" ]; then
        error "--file 和 --content 不能同时指定"
        show_help
    fi

    # 读取评论内容
    if [ -n "$comment_file" ]; then
        if [ ! -f "$comment_file" ]; then
            error "文件不存在: $comment_file"
            exit 1
        fi
        info "从文件读取评论内容: $comment_file"
        comment_content=$(cat "$comment_file")
    else
        info "使用指定的评论内容"
    fi

    # 检查评论内容是否为空
    if [ -z "$comment_content" ]; then
        error "评论内容为空"
        exit 1
    fi

    # 解析工作项输入
    local workitem_id
    workitem_id=$(parse_workitem_input "$workitem_input")

    # 发表评论
    info "准备发表评论..."
    info "评论内容长度: $(echo -n "$comment_content" | wc -c) 字节"
    post_comment "$workitem_id" "$comment_content"
}

# 执行主函数
main "$@"
