#!/bin/bash
# 解决云效合并请求中所有未解决的评论（包含行内评论和全局评论）
# 用法: ./resolve_all_comments.sh --mr <MR_URL>

set -euo pipefail

# === 参数解析 ===
MR_URL=""

parse_args() {
    if [[ "${1:-}" == "--help" ]] || [[ "${1:-}" == "-h" ]]; then
        show_help
        exit 0
    fi

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --help|-h)
                show_help
                exit 0
                ;;
            --mr)
                MR_URL="$2"
                shift 2
                ;;
            *)
                echo "未知参数: $1" >&2
                show_usage
                exit 1
                ;;
        esac
    done
}

show_usage() {
    echo "用法:" >&2
    echo "  $0 --mr <MR_URL>" >&2
    echo "" >&2
    echo "使用 '$0 --help' 查看详细帮助信息" >&2
}

show_help() {
    cat << 'HELP'
云效MR评论批量解决工具

功能:
  列出指定合并请求中所有未解决的评论（包括 GLOBAL_COMMENT 和 INLINE_COMMENT），
  并将它们全部标记为已解决。

用法:
  bash resolve_all_comments.sh --mr <MR_URL>

参数说明:
  --mr <url>        云效合并请求的完整URL (必需)
  --help, -h        显示此帮助信息

使用示例:
  bash ~/.claude/skills/post-mr-comments/resolve_all_comments.sh \
    --mr "https://codeup.aliyun.com/org/repo/change/123/diffs"

环境变量:
  YUNXIAO_TOKEN     云效访问令牌 (可选，有默认值)

HELP
}

# === 环境变量 ===
YUNXIAO_TOKEN="${YUNXIAO_TOKEN:-}"
if [ -z "$YUNXIAO_TOKEN" ]; then
    echo "ℹ️ 使用默认的YUNXIAO_TOKEN值" >&2
    YUNXIAO_TOKEN="pt-JBr8HyP7Wclma2kqV8SIcngC_91869073-5d01-4fde-8bf5-5533e246c3f6"
fi

API_DOMAIN="openapi-rdc.aliyuncs.com"

# === 核心函数 ===
parse_url() {
    local url="$1"
    url="${url%/diffs}"

    if [[ "$url" =~ https://codeup\.aliyun\.com/([^/]+)/(.+)/change/([0-9]+) ]]; then
        ORGANIZATION_ID="${BASH_REMATCH[1]}"
        PROJECT_PATH="${BASH_REMATCH[2]}"
        LOCAL_ID="${BASH_REMATCH[3]}"
        PATH_WITH_NAMESPACE="${ORGANIZATION_ID}/${PROJECT_PATH}"
        return 0
    else
        echo "⚠️无法解析 URL: $url" >&2
        return 1
    fi
}

get_repository_id() {
    local org_id="$1"
    local path_with_namespace="$2"
    local repo_name="${path_with_namespace##*/}"

    local response=$(curl -s -X 'GET' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories?search=${repo_name}&page=1&per_page=50" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}")

    local repo_id=$(echo "$response" | jq -r ".[] | select(.pathWithNamespace == \"${path_with_namespace}\") | .id" 2>/dev/null)

    if [ -z "$repo_id" ] || [ "$repo_id" == "null" ]; then
        echo "⚠️未找到匹配的仓库: $path_with_namespace" >&2
        return 1
    fi

    echo "$repo_id"
}

# 列出未解决的评论
list_unresolved_comments() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"
    local type="$4" # GLOBAL_COMMENT or INLINE_COMMENT

    local request_body="{\"comment_type\": \"${type}\", \"resolved\": false}"

    local response=$(curl -s -X 'POST' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/changeRequests/${local_id}/comments/list" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}" \
        --data "$request_body")

    echo "$response"
}

# 解决单个评论
resolve_comment() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"
    local comment_id="$4"
    local type="$5"
    local timestamp="$6"

    local content="请参考最新的评审内容-${timestamp}"
    if [ "$type" == "GLOBAL_COMMENT" ]; then
        content="<此评论已被新的评审报告替代>-${timestamp}"
    fi

    local request_body="{\"content\": \"${content}\", \"resolved\": true}"

    local response=$(curl -s -X 'PUT' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/changeRequests/${local_id}/comments/${comment_id}" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}" \
        --data "$request_body")

    echo "$response"
}

# 解决所有未解决的评论
resolve_all_unresolved() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"

    # 生成时间戳 (格式: yyyyMMdd HH:mm:ss)
    local timestamp=$(date "+%Y%m%d %H:%M:%S")
    local total_count=0

    for type in "GLOBAL_COMMENT" "INLINE_COMMENT"; do
        echo "📋 获取未解决的 ${type} 列表..." >&2
        local comments_response=$(list_unresolved_comments "$org_id" "$repo_id" "$local_id" "$type")

        # 提取所有评论 ID
        local comment_ids=$(echo "$comments_response" | jq -r '.[].comment_biz_id // empty' 2>/dev/null)

        if [ -z "$comment_ids" ]; then
            echo "✅ 没有未解决的 ${type}" >&2
            continue
        fi

        local count=0
        while IFS= read -r comment_id; do
            if [ -n "$comment_id" ]; then
                echo "  🔄 解决 ${type}: $comment_id" >&2
                resolve_comment "$org_id" "$repo_id" "$local_id" "$comment_id" "$type" "$timestamp" > /dev/null
                ((count++))
            fi
        done <<< "$comment_ids"
        echo "✅ 已解决 $count 个 ${type}" >&2
        total_count=$((total_count + count))
    done

    echo "🎉 共计已解决 $total_count 个评论" >&2
}

# === 主流程 ===
main() {
    parse_args "$@"

    if [ -z "$MR_URL" ]; then
        echo "❌ 缺少必要参数: MR_URL" >&2
        show_usage
        exit 1
    fi

    parse_url "$MR_URL" || exit 1
    REPOSITORY_ID=$(get_repository_id "$ORGANIZATION_ID" "$PATH_WITH_NAMESPACE") || exit 1

    resolve_all_unresolved "$ORGANIZATION_ID" "$REPOSITORY_ID" "$LOCAL_ID"
}

main "$@"
