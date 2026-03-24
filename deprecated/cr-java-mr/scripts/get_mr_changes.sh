#!/bin/bash
# 获取云效合并请求的变更信息和完整diff内容
# 用法: ./get_mr_changes.sh <MR_URL>
# 输出: JSON格式的变更信息，包含完整的diff内容

set -e

MR_URL="$1"
YUNXIAO_TOKEN="${YUNXIAO_TOKEN}"
API_DOMAIN="openapi-rdc.aliyuncs.com"

if [ -z "$MR_URL" ]; then
    echo "用法: $0 <MR_URL>" >&2
    echo "示例: $0 https://codeup.aliyun.com/6189f099041d450d2c253abc/tech/project/change/123" >&2
    exit 1
fi

if [ -z "$YUNXIAO_TOKEN" ]; then
    echo "错误: 未设置 YUNXIAO_TOKEN 环境变量" >&2
    exit 1
fi

# 解析 MR URL
parse_url() {
    local url="$1"
    url="${url%/diffs}"
    
    if [[ "$url" =~ https://codeup\.aliyun\.com/([^/]+)/(.+)/change/([0-9]+) ]]; then
        ORGANIZATION_ID="${BASH_REMATCH[1]}"
        PROJECT_PATH="${BASH_REMATCH[2]}"
        LOCAL_ID="${BASH_REMATCH[3]}"
        PATH_WITH_NAMESPACE="${ORGANIZATION_ID}/${PROJECT_PATH}"
        
        echo "解析结果:" >&2
        echo "  组织ID: $ORGANIZATION_ID" >&2
        echo "  项目路径: $PROJECT_PATH" >&2
        echo "  MR ID: $LOCAL_ID" >&2
        return 0
    else
        echo "无法解析 URL: $url" >&2
        return 1
    fi
}

# 搜索仓库获取 repositoryId
get_repository_id() {
    local org_id="$1"
    local path_with_namespace="$2"
    local repo_name="${path_with_namespace##*/}"
    
    echo "搜索仓库: $repo_name ..." >&2
    
    local response=$(curl -s -X 'GET' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories?search=${repo_name}&page=1&per_page=50" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}")
    
    local repo_id=$(echo "$response" | jq -r ".[] | select(.pathWithNamespace == \"${path_with_namespace}\") | .id" 2>/dev/null)
    
    if [ -z "$repo_id" ] || [ "$repo_id" == "null" ]; then
        echo "未找到匹配的仓库: $path_with_namespace" >&2
        echo "API响应: $response" >&2
        return 1
    fi
    
    echo "找到仓库ID: $repo_id" >&2
    echo "$repo_id"
}

# 获取 MR 详情（包含源分支和目标分支）
get_mr_detail() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"
    
    echo "获取MR详情..." >&2
    
    local response=$(curl -s -X 'GET' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/changeRequests/${local_id}" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}")
    
    SOURCE_BRANCH=$(echo "$response" | jq -r '.sourceBranch' 2>/dev/null)
    TARGET_BRANCH=$(echo "$response" | jq -r '.targetBranch' 2>/dev/null)
    MR_TITLE=$(echo "$response" | jq -r '.title' 2>/dev/null)
    MR_AUTHOR=$(echo "$response" | jq -r '.author.name' 2>/dev/null)
    MR_STATUS=$(echo "$response" | jq -r '.status' 2>/dev/null)
    
    if [ -z "$SOURCE_BRANCH" ] || [ "$SOURCE_BRANCH" == "null" ]; then
        echo "未能获取MR详情" >&2
        echo "API响应: $response" >&2
        return 1
    fi
    
    echo "MR信息:" >&2
    echo "  标题: $MR_TITLE" >&2
    echo "  作者: $MR_AUTHOR" >&2
    echo "  状态: $MR_STATUS" >&2
    echo "  源分支: $SOURCE_BRANCH" >&2
    echo "  目标分支: $TARGET_BRANCH" >&2
}

# 获取 MR 的 PatchSet 版本信息
get_patch_sets() {
    local org_id="$1"
    local repo_id="$2"  
    local local_id="$3"
    
    echo "获取MR版本信息..." >&2
    
    local response=$(curl -s -X 'GET' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/changeRequests/${local_id}/diffs/patches" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}")
    
    local to_patch=$(echo "$response" | jq -r '[.[] | select(.relatedMergeItemType == "MERGE_SOURCE")] | max_by(.versionNo) | .patchSetBizId' 2>/dev/null)
    local from_patch=$(echo "$response" | jq -r '[.[] | select(.relatedMergeItemType == "MERGE_TARGET")] | min_by(.versionNo) | .patchSetBizId' 2>/dev/null)
    
    if [ -z "$to_patch" ] || [ "$to_patch" == "null" ] || [ -z "$from_patch" ] || [ "$from_patch" == "null" ]; then
        echo "未能获取版本信息" >&2
        echo "API响应: $response" >&2
        return 1
    fi
    
    echo "版本信息:" >&2
    echo "  FROM (目标分支): $from_patch" >&2
    echo "  TO (源分支): $to_patch" >&2
    
    echo "${from_patch}|${to_patch}"
}

# 获取完整的代码比较内容（包含diff）
get_compare_diffs() {
    local org_id="$1"
    local repo_id="$2"
    local from_branch="$3"
    local to_branch="$4"
    
    echo "获取完整diff内容..." >&2
    
    # URL编码分支名（处理特殊字符）
    local encoded_from=$(echo -n "$from_branch" | jq -sRr @uri)
    local encoded_to=$(echo -n "$to_branch" | jq -sRr @uri)
    
    local response=$(curl -s -X 'GET' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/compares?from=${encoded_from}&to=${encoded_to}&sourceType=branch&targetType=branch" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}")
    
    local diff_count=$(echo "$response" | jq '.diffs | length' 2>/dev/null)
    
    if [ -z "$diff_count" ] || [ "$diff_count" == "null" ]; then
        echo "未能获取diff内容" >&2
        echo "API响应: $response" >&2
        return 1
    fi
    
    echo "获取到 ${diff_count} 个文件的diff" >&2
    echo "$response"
}

# 主流程
main() {
    parse_url "$MR_URL" || exit 1
    REPOSITORY_ID=$(get_repository_id "$ORGANIZATION_ID" "$PATH_WITH_NAMESPACE") || exit 1
    get_mr_detail "$ORGANIZATION_ID" "$REPOSITORY_ID" "$LOCAL_ID" || exit 1
    PATCH_INFO=$(get_patch_sets "$ORGANIZATION_ID" "$REPOSITORY_ID" "$LOCAL_ID") || exit 1
    FROM_PATCH="${PATCH_INFO%|*}"
    TO_PATCH="${PATCH_INFO#*|}"
    
    # 获取完整的diff内容
    COMPARE_RESULT=$(get_compare_diffs "$ORGANIZATION_ID" "$REPOSITORY_ID" "$TARGET_BRANCH" "$SOURCE_BRANCH") || exit 1
    
    # 提取diffs数组和commits信息
    DIFFS=$(echo "$COMPARE_RESULT" | jq '.diffs')
    COMMITS=$(echo "$COMPARE_RESULT" | jq '.commits')
    
    # 构建最终输出
    jq -n \
        --arg orgId "$ORGANIZATION_ID" \
        --arg repoId "$REPOSITORY_ID" \
        --argjson localId "$LOCAL_ID" \
        --arg mrTitle "$MR_TITLE" \
        --arg mrAuthor "$MR_AUTHOR" \
        --arg mrStatus "$MR_STATUS" \
        --arg sourceBranch "$SOURCE_BRANCH" \
        --arg targetBranch "$TARGET_BRANCH" \
        --arg fromPatch "$FROM_PATCH" \
        --arg toPatch "$TO_PATCH" \
        --argjson diffs "$DIFFS" \
        --argjson commits "$COMMITS" \
        '{
          organizationId: $orgId,
          repositoryId: $repoId,
          localId: $localId,
          mrInfo: {
            title: $mrTitle,
            author: $mrAuthor,
            status: $mrStatus,
            sourceBranch: $sourceBranch,
            targetBranch: $targetBranch
          },
          patchSetInfo: {
            fromPatchSetBizId: $fromPatch,
            toPatchSetBizId: $toPatch
          },
          commits: $commits,
          diffs: $diffs
        }'
}

main
