#!/bin/bash
# 向云效合并请求发表评论
# 推荐用法 (--file 方式，更稳定):
#   全局评论: ./post_comment.sh --file /path/to/comment.md --mr <MR_URL>
#   行内评论: ./post_comment.sh --file /path/to/comment.md --mr <MR_URL> --path <FILE_PATH> --line <LINE_NUMBER>
#
# 兼容用法 (位置参数):
#   行内评论: ./post_comment.sh <MR_URL> INLINE_COMMENT <FILE_PATH> <LINE_NUMBER> <CONTENT>
#   全局评论: ./post_comment.sh <MR_URL> GLOBAL_COMMENT "" "" <CONTENT>

set -euo pipefail

# 早期处理 --help，避免不必要的警告信息
if [[ "${1:-}" == "--help" ]] || [[ "${1:-}" == "-h" ]]; then
    SHOW_HELP_EARLY=true
else
    SHOW_HELP_EARLY=false
fi

# === 参数解析 ===
MR_URL=""
COMMENT_TYPE="GLOBAL_COMMENT"
FILE_PATH=""
LINE_NUMBER=""
CONTENT=""
CONTENT_FILE=""
RESOLVE_ALL=""  # 空=默认行为(GLOBAL_COMMENT自动resolve), true=强制resolve, false=禁用resolve
FORCE_RESOLVED=false  # 是否强制将评论标记为已解决

parse_args() {
    # 处理 --help 参数
    if [[ "${1:-}" == "--help" ]] || [[ "${1:-}" == "-h" ]]; then
        show_help
        exit 0
    fi
    
    # 检测是否使用命名参数模式
    if [[ "${1:-}" == "--"* ]]; then
        while [[ $# -gt 0 ]]; do
            case "$1" in
                --help|-h)
                    show_help
                    exit 0
                    ;;
                --file)
                    CONTENT_FILE="$2"
                    shift 2
                    ;;
                --mr)
                    MR_URL="$2"
                    shift 2
                    ;;
                --path)
                    FILE_PATH="$2"
                    COMMENT_TYPE="INLINE_COMMENT"
                    shift 2
                    ;;
                --line)
                    LINE_NUMBER="$2"
                    shift 2
                    ;;
                --type)
                    COMMENT_TYPE="$2"
                    shift 2
                    ;;
                --content)
                    CONTENT="$2"
                    shift 2
                    ;;
                --resolve-all)
                    RESOLVE_ALL=true
                    shift
                    ;;
                --no-resolve)
                    RESOLVE_ALL=false
                    shift
                    ;;
                --resolved)
                    FORCE_RESOLVED=true
                    shift
                    ;;
                *)
                    echo "未知参数: $1" >&2
                    show_usage
                    exit 1
                    ;;
            esac
        done
        
        # 从文件读取内容
        if [ -n "$CONTENT_FILE" ]; then
            if [ ! -f "$CONTENT_FILE" ]; then
                echo "❌ 文件不存在: $CONTENT_FILE" >&2
                exit 1
            fi
            CONTENT=$(cat "$CONTENT_FILE")
        fi
    else
        # 兼容旧的位置参数模式
        MR_URL="${1:-}"
        COMMENT_TYPE="${2:-GLOBAL_COMMENT}"
        FILE_PATH="${3:-}"
        LINE_NUMBER="${4:-}"
        CONTENT="${5:-}"
    fi
}

show_usage() {
    echo "用法:" >&2
    echo "" >&2
    echo "  推荐方式 (使用文件):" >&2
    echo "    $0 --file /path/to/comment.md --mr <MR_URL>" >&2
    echo "    $0 --file /path/to/comment.md --mr <MR_URL> --path <FILE_PATH> --line <LINE_NUMBER>" >&2
    echo "" >&2
    echo "  兼容方式 (位置参数):" >&2
    echo "    $0 <MR_URL> INLINE_COMMENT <FILE_PATH> <LINE_NUMBER> <CONTENT>" >&2
    echo "    $0 <MR_URL> GLOBAL_COMMENT \"\" \"\" <CONTENT>" >&2
    echo "" >&2
    echo "使用 '$0 --help' 查看详细帮助信息" >&2
}

show_help() {
    cat << 'HELP'
云效MR评论发表工具

⭐ 推荐用法 (使用文件方式，更稳妥):

  全局评论 (默认会自动解决旧评论):
    bash post_comment.sh --file /path/to/comment.md --mr <MR_URL>

  行内评论:
    bash post_comment.sh --file /path/to/comment.md --mr <MR_URL> --path <FILE_PATH> --line <LINE_NUMBER>

  禁用自动解决旧评论:
    bash post_comment.sh --file /path/to/comment.md --mr <MR_URL> --no-resolve

参数说明:
  --file <path>     评论内容文件路径 (推荐)
  --mr <url>        云效合并请求的完整URL (必需)
  --path <path>     目标文件相对路径 (行内评论需要)
  --line <number>   代码行号 (行内评论需要)
  --type <type>     评论类型: GLOBAL_COMMENT 或 INLINE_COMMENT (可选,自动推断)
  --content <text>  直接传递评论内容 (不推荐用于长内容)
  --no-resolve      禁用自动解决旧评论 (GLOBAL_COMMENT 默认会自动解决)
  --resolve-all     强制解决旧评论 (用于非 GLOBAL_COMMENT 场景)
  --resolved        强制将评论标记为已解决 (用于无问题的评审报告)
  --help, -h        显示此帮助信息

默认行为:
  - GLOBAL_COMMENT: 自动解决所有未解决的旧评论，然后发布新评论
  - INLINE_COMMENT: 不自动解决旧评论

兼容用法 (位置参数，不推荐):
  行内评论: post_comment.sh <MR_URL> INLINE_COMMENT <FILE_PATH> <LINE_NUMBER> <CONTENT>
  全局评论: post_comment.sh <MR_URL> GLOBAL_COMMENT "" "" <CONTENT>

使用示例:

  # 1. 全局评论 (自动解决旧评论)
  cat > /tmp/comment.md << 'EOF'
  ## 代码审查结果
  ✅ 建议通过
  EOF
  bash post_comment.sh --file /tmp/comment.md --mr "https://codeup.aliyun.com/org/repo/change/123/diffs"

  # 2. 全局评论但保留旧评论
  bash post_comment.sh --file /tmp/comment.md --mr "https://..." --no-resolve

  # 3. 行内评论
  echo "建议提取为常量" > /tmp/inline.md
  bash post_comment.sh --file /tmp/inline.md --mr "https://..." --path "src/UserService.java" --line 45

环境变量:
  YUNXIAO_TOKEN     云效访问令牌 (可选，有默认值)

HELP
}

# 早期处理 --help，在环境变量初始化之前退出
if [ "$SHOW_HELP_EARLY" = true ]; then
    show_help
    exit 0
fi

# === 环境变量 ===
FROM_PATCH_SET_BIZ_ID="${FROM_PATCH_SET_BIZ_ID:-}"
TO_PATCH_SET_BIZ_ID="${TO_PATCH_SET_BIZ_ID:-}"
PATCH_SET_BIZ_ID="${PATCH_SET_BIZ_ID:-$TO_PATCH_SET_BIZ_ID}"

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

get_patch_set_ids() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"
    
    local response=$(curl -s -X 'GET' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/changeRequests/${local_id}/diffs/patches" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}")
    
    TO_PATCH_SET_BIZ_ID=$(echo "$response" | jq -r '[.[] | select(.relatedMergeItemType == "MERGE_SOURCE")] | max_by(.versionNo) | .patchSetBizId' 2>/dev/null)
    FROM_PATCH_SET_BIZ_ID=$(echo "$response" | jq -r '[.[] | select(.relatedMergeItemType == "MERGE_TARGET")] | min_by(.versionNo) | .patchSetBizId' 2>/dev/null)
    PATCH_SET_BIZ_ID="$TO_PATCH_SET_BIZ_ID"
}

escape_json() {
    local str="$1"
    str="${str//\\/\\\\}"
    str="${str//\"/\\\"}"
    str="${str//$'\n'/\\n}"
    str="${str//$'\r'/\\r}"
    str="${str//$'\t'/\\t}"
    echo "$str"
}

# 列出未解决的全局评论
list_unresolved_comments() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"
    
    # 只列出 GLOBAL_COMMENT 类型的未解决评论
    local request_body='{"comment_type": "GLOBAL_COMMENT", "resolved": false}'
    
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
    
    local request_body='{"content": "<此评论已被新的评审报告替代>", "resolved": true}'
    
    local response=$(curl -s -X 'PUT' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/changeRequests/${local_id}/comments/${comment_id}" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}" \
        --data "$request_body")
    
    echo "$response"
}

# 解决所有未解决的评论
resolve_all_unresolved_comments() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"
    
    echo "📋 获取未解决的评论列表..." >&2
    local comments_response=$(list_unresolved_comments "$org_id" "$repo_id" "$local_id")
    
    # 提取所有评论 ID (API 返回的字段是 comment_biz_id)
    local comment_ids=$(echo "$comments_response" | jq -r '.[].comment_biz_id // empty' 2>/dev/null)
    
    if [ -z "$comment_ids" ]; then
        echo "✅ 没有未解决的评论" >&2
        return 0
    fi
    
    local count=0
    while IFS= read -r comment_id; do
        if [ -n "$comment_id" ]; then
            echo "  🔄 解决评论: $comment_id" >&2
            resolve_comment "$org_id" "$repo_id" "$local_id" "$comment_id" > /dev/null
            ((count++))
        fi
    done <<< "$comment_ids"
    
    echo "✅ 已解决 $count 个评论" >&2
}

post_comment() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"

    local escaped_content=$(escape_json "$CONTENT")

    # 判断是否应该标记为 resolved
    local resolved="false"

    # 如果使用了 --resolved 参数，强制标记为已解决
    if [ "$FORCE_RESOLVED" = true ]; then
        resolved="true"
    # 否则使用原有的自动判断逻辑
    elif [[ "$CONTENT" == *"未发现任何严重问题"* ]] || [[ "$CONTENT" == *"恭喜🎉"* ]] || [[ "$CONTENT" == *"✅ 建议通过"* ]]; then
        resolved="true"
    fi
    
    local request_body=""
    if [ "$COMMENT_TYPE" == "INLINE_COMMENT" ]; then
        request_body=$(cat <<EOF
{
  "comment_type": "INLINE_COMMENT",
  "content": "${escaped_content}",
  "file_path": "${FILE_PATH}",
  "line_number": ${LINE_NUMBER:-1},
  "patchset_biz_id": "${PATCH_SET_BIZ_ID}",
  "from_patchset_biz_id": "${FROM_PATCH_SET_BIZ_ID}",
  "to_patchset_biz_id": "${TO_PATCH_SET_BIZ_ID}",
  "draft": false,
  "resolved": ${resolved}
}
EOF
)
    else
        request_body=$(cat <<EOF
{
  "comment_type": "GLOBAL_COMMENT",
  "content": "${escaped_content}",
  "patchset_biz_id": "${PATCH_SET_BIZ_ID}",
  "draft": false,
  "resolved": ${resolved}
}
EOF
)
    fi
    
    echo "发表 ${COMMENT_TYPE} 评论..." >&2
    if [ "$COMMENT_TYPE" == "INLINE_COMMENT" ]; then
        echo "  文件: ${FILE_PATH}" >&2
        echo "  行号: ${LINE_NUMBER}" >&2
    fi
    
    local response=$(curl -s -X 'POST' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/changeRequests/${local_id}/comments" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}" \
        --data "$request_body")
    
    local comment_id=$(echo "$response" | jq -r '.commentBizId // .comment_biz_id // empty' 2>/dev/null)
    local error_code=$(echo "$response" | jq -r '.errorCode // empty' 2>/dev/null)

    if [ -n "$comment_id" ]; then
        echo "✅ 评论发表成功 (ID: $comment_id)" >&2
        echo "$response"
    else
        echo "❌ 评论发表失败" >&2
        if [ "$error_code" == "SYSTEM_UNKNOWN_ERROR" ]; then
             echo "⚠️ 系统未知错误，请检查 MR 状态或重试" >&2
        fi
        echo "响应: $response" >&2
        exit 1
    fi
}

# === 主流程 ===
main() {
    parse_args "$@"
    
    if [ -z "$MR_URL" ] || [ -z "$CONTENT" ]; then
        echo "❌ 缺少必要参数: MR_URL 或 CONTENT" >&2
        show_usage
        exit 1
    fi
    
    parse_url "$MR_URL" || exit 1
    REPOSITORY_ID=$(get_repository_id "$ORGANIZATION_ID" "$PATH_WITH_NAMESPACE") || exit 1
    
    if [ -z "$PATCH_SET_BIZ_ID" ] || [ "$PATCH_SET_BIZ_ID" == "null" ]; then
        get_patch_set_ids "$ORGANIZATION_ID" "$REPOSITORY_ID" "$LOCAL_ID"
    fi
    
    # GLOBAL_COMMENT 默认先解决所有未解决的评论，保持评论区整洁
    # 可以通过 --no-resolve 禁用此行为
    if [ "$COMMENT_TYPE" == "GLOBAL_COMMENT" ] && [ "$RESOLVE_ALL" != "false" ]; then
        resolve_all_unresolved_comments "$ORGANIZATION_ID" "$REPOSITORY_ID" "$LOCAL_ID"
    fi
    
    post_comment "$ORGANIZATION_ID" "$REPOSITORY_ID" "$LOCAL_ID"
}

main "$@"
