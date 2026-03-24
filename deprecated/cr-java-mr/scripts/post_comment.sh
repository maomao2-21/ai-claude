#!/bin/bash
# 发表评论到云效合并请求
# 用法: 
#   行内评论: ./post_comment.sh <MR_URL> INLINE_COMMENT <FILE_PATH> <LINE_NUMBER> <CONTENT>
#   全局评论: ./post_comment.sh <MR_URL> GLOBAL_COMMENT "" "" <CONTENT>

set -e

MR_URL="$1"
COMMENT_TYPE="$2"
FILE_PATH="$3"
LINE_NUMBER="$4"
CONTENT="$5"

FROM_PATCH_SET_BIZ_ID="${FROM_PATCH_SET_BIZ_ID:-}"
TO_PATCH_SET_BIZ_ID="${TO_PATCH_SET_BIZ_ID:-}"
PATCH_SET_BIZ_ID="${PATCH_SET_BIZ_ID:-$TO_PATCH_SET_BIZ_ID}"

YUNXIAO_TOKEN="${YUNXIAO_TOKEN}"
API_DOMAIN="openapi-rdc.aliyuncs.com"

if [ -z "$MR_URL" ] || [ -z "$COMMENT_TYPE" ] || [ -z "$CONTENT" ]; then
    echo "用法:" >&2
    echo "  行内评论: $0 <MR_URL> INLINE_COMMENT <FILE_PATH> <LINE_NUMBER> <CONTENT>" >&2
    echo "  全局评论: $0 <MR_URL> GLOBAL_COMMENT \"\" \"\" <CONTENT>" >&2
    exit 1
fi

if [ -z "$YUNXIAO_TOKEN" ]; then
    echo "错误: 未设置 YUNXIAO_TOKEN 环境变量" >&2
    exit 1
fi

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
        echo "无法解析 URL: $url" >&2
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
        echo "未找到匹配的仓库: $path_with_namespace" >&2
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

post_comment() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"
    
    local escaped_content=$(escape_json "$CONTENT")
    
    local resolved="false"
    if [[ "$CONTENT" == *"未发现任何严重问题"* ]] || [[ "$CONTENT" == *"恭喜🎉"* ]] || [[ "$CONTENT" == *"✅ 建议通过"* ]]; then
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
    if [ -n "$comment_id" ]; then
        echo "✅ 评论发表成功 (ID: $comment_id)" >&2
        echo "$response"
    else
        echo "❌ 评论发表失败" >&2
        echo "响应: $response" >&2
        exit 1
    fi
}

main() {
    parse_url "$MR_URL" || exit 1
    REPOSITORY_ID=$(get_repository_id "$ORGANIZATION_ID" "$PATH_WITH_NAMESPACE") || exit 1
    
    if [ -z "$PATCH_SET_BIZ_ID" ] || [ "$PATCH_SET_BIZ_ID" == "null" ]; then
        get_patch_set_ids "$ORGANIZATION_ID" "$REPOSITORY_ID" "$LOCAL_ID"
    fi
    
    post_comment "$ORGANIZATION_ID" "$REPOSITORY_ID" "$LOCAL_ID"
}

main
