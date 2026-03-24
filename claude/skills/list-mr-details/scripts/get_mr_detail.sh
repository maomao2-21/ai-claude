#!/usr/bin/env bash
# 获取云效合并请求的详细信息
# 用法: ./get_mr_detail.sh <MR_URLS>
# 支持多个URL，用逗号分隔
# 输出: JSON数组格式的MR详情，包含源分支信息

set -e

MR_URLS="$1"
YUNXIAO_TOKEN="${YUNXIAO_TOKEN:-}"
API_DOMAIN="openapi-rdc.aliyuncs.com"

if [ -z "$MR_URLS" ]; then
    echo "用法: $0 <MR_URLS>" >&2
    echo "示例（单个）: $0 https://codeup.aliyun.com/6189f099041d450d2c253abc/tech/project/change/123" >&2
    echo "示例（多个）: $0 \"url1,url2,url3\"" >&2
    exit 1
fi

if [ -z "$YUNXIAO_TOKEN" ]; then
    echo "ℹ️ 使用默认的YUNXIAO_TOKEN值" >&2
    YUNXIAO_TOKEN="pt-JBr8HyP7Wclma2kqV8SIcngC_91869073-5d01-4fde-8bf5-5533e246c3f6"
fi

# 缓存已查询的仓库ID，避免重复查询（使用文件临时存储）
CACHE_FILE=$(mktemp)
trap "rm -f $CACHE_FILE" EXIT

# 解析 MR URL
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

# 搜索仓库获取 repositoryId（带缓存）
get_repository_id() {
    local org_id="$1"
    local path_with_namespace="$2"
    local cache_key="${org_id}:${path_with_namespace}"

    # 检查缓存
    local cached_id=$(grep "^${cache_key}=" "$CACHE_FILE" 2>/dev/null | cut -d'=' -f2)
    if [ -n "$cached_id" ]; then
        echo "$cached_id"
        return 0
    fi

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
    # 缓存结果
    echo "${cache_key}=${repo_id}" >> "$CACHE_FILE"
    echo "$repo_id"
}

# 获取 MR 详情
get_mr_detail() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"

    # 调用云效 API 获取 MR 详情
    # API: /api/v4/projects/{repositoryId}/merge_requests/{localId}/detail
    local response=$(curl -s -X 'GET' \
        "https://${API_DOMAIN}/api/v4/projects/${repo_id}/merge_requests/${local_id}/detail" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}")

    # 检查是否成功
    local success=$(echo "$response" | jq -r '.success // empty' 2>/dev/null)

    if [ "$success" == "true" ]; then
        echo "$response"
    else
        # 如果 v4 API 失败，尝试 oapi/v1 API
        response=$(curl -s -X 'GET' \
            "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/changeRequests/${local_id}" \
            -H 'Content-Type: application/json' \
            -H "x-yunxiao-token: ${YUNXIAO_TOKEN}")
        echo "$response"
    fi
}

# 获取 commit 详情（作者、提交者、消息）
get_commit_info() {
    local org_id="$1"
    local repo_id="$2"
    local commit_sha="$3"

    if [ -z "$commit_sha" ] || [ "$commit_sha" == "null" ]; then
        echo "null"
        return
    fi

    echo "  获取提交详情: ${commit_sha:0:8}..." >&2

    # 调用云效 API 获取 commit 详情
    # API: GET /oapi/v1/codeup/organizations/{org}/repositories/{repo}/commits/{sha}
    local response=$(curl -s -X 'GET' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/commits/${commit_sha}" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}")

    # 检查是否有错误
    local error_code=$(echo "$response" | jq -r '.errorCode // empty' 2>/dev/null)

    if [ -z "$error_code" ]; then
        # 提取 message、authorName、committerName
        local commit_info=$(echo "$response" | jq '{
            message: .message,
            authorName: .authorName,
            committerName: .committerName
        }' 2>/dev/null)
        echo "$commit_info"
    else
        local error_msg=$(echo "$response" | jq -r '.errorMessage // "未知错误"' 2>/dev/null)
        echo "  获取提交详情失败: $error_msg" >&2
        echo "null"
    fi
}

# 获取 MR 最新版本（patchset）
get_mr_latest_patchset() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"

    echo "  获取版本列表..." >&2

    # 调用云效 API 获取 MR 版本列表
    # API: GET /oapi/v1/codeup/organizations/{org}/repositories/{repo}/changeRequests/{localId}/diffs/patches
    local response=$(curl -s -X 'GET' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/changeRequests/${local_id}/diffs/patches" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}")

    # 检查是否为数组（成功）还是错误对象
    local is_array=$(echo "$response" | jq 'if type == "array" then true else false end' 2>/dev/null)

    if [ "$is_array" == "true" ]; then
        # 只筛选 MERGE_SOURCE 类型的版本（用户提交的版本）
        local source_patches=$(echo "$response" | jq '[.[] | select(.relatedMergeItemType == "MERGE_SOURCE")]' 2>/dev/null)
        local patch_count=$(echo "$source_patches" | jq 'length' 2>/dev/null)
        echo "  找到 ${patch_count:-0} 个版本" >&2

        # 只返回最新的一个版本（按 versionNo 降序排序后取第一条），仅保留关键字段
        local latest_patchset=$(echo "$source_patches" | jq 'sort_by(.versionNo) | reverse | .[0] // null | if . then {commit_id: .commitId, create_time: .createTime, patchset_name: .patchSetName} else null end' 2>/dev/null)
        
        # 如果有 commit_id，获取提交者信息并合并
        if [ "$latest_patchset" != "null" ]; then
            local commit_id=$(echo "$latest_patchset" | jq -r '.commit_id // empty' 2>/dev/null)
            if [ -n "$commit_id" ]; then
                local commit_info=$(get_commit_info "$org_id" "$repo_id" "$commit_id")
                if [ "$commit_info" != "null" ]; then
                    # 合并 patchset 和 commit_info
                    latest_patchset=$(echo "$latest_patchset" "$commit_info" | jq -s '.[0] * .[1]' 2>/dev/null)
                fi
            fi
        fi
        
        echo "$latest_patchset"
    else
        local error_msg=$(echo "$response" | jq -r '.errorMessage // "未知错误"' 2>/dev/null)
        echo "  获取版本失败: $error_msg" >&2
        echo "null"
    fi
}

# 获取 MR 评论信息（GLOBAL评论）
get_mr_comments_info() {
    local org_id="$1"
    local repo_id="$2"
    local local_id="$3"

    echo "  获取评论列表..." >&2

    # 调用云效 API 获取 MR 评论
    # API: POST /oapi/v1/codeup/organizations/{org}/repositories/{repo}/changeRequests/{localId}/comments/list
    local response=$(curl -s -X 'POST' \
        "https://${API_DOMAIN}/oapi/v1/codeup/organizations/${org_id}/repositories/${repo_id}/changeRequests/${local_id}/comments/list" \
        -H 'Content-Type: application/json' \
        -H "x-yunxiao-token: ${YUNXIAO_TOKEN}" \
        -d '{}')

    # 检查是否为数组（成功）还是错误对象
    local is_array=$(echo "$response" | jq 'if type == "array" then true else false end' 2>/dev/null)

    if [ "$is_array" == "true" ]; then
        local global_comments=$(echo "$response" | jq '[.[] | select(.comment_type == "GLOBAL_COMMENT")] | sort_by(.comment_time) | reverse' 2>/dev/null)
        local comment_count=$(echo "$global_comments" | jq 'length' 2>/dev/null)
        echo "  找到 ${comment_count:-0} 条 GLOBAL 评论" >&2

        local comments_file=""
        local recent_comments="[]"

        if [ "$comment_count" -gt 0 ]; then
            local timestamp=$(date +%s)
            mkdir -p ./code_review
            comments_file="./code_review/global_comments_${local_id}_${timestamp}.txt"

            echo "$global_comments" | jq -r '.[] | "### \(.author.name) (\(.comment_time))\n\n\(.content)\n\n---\n"' > "$comments_file"
            echo "  已保存评论到: $comments_file" >&2

            recent_comments=$(echo "$global_comments" | jq '[.[0, 1, 2] | select(. != null) | {author_name: .author.name, comment_time: .comment_time, content: .content, comment_type: .comment_type}]' 2>/dev/null)
        fi

        jq -n \
            --argjson recent "$recent_comments" \
            --arg file "$comments_file" \
            '{recentComments: $recent, allCommentsFile: $file}'
    else
        local error_msg=$(echo "$response" | jq -r '.errorMessage // "未知错误"' 2>/dev/null)
        echo "  获取评论失败: $error_msg" >&2
        echo '{"recentComments": [], "allCommentsFile": ""}'
    fi
}

# 处理单个 URL 并返回 JSON 对象
process_single_url() {
    local url="$1"
    local index="$2"

    echo "" >&2
    echo "========== 处理 MR #$index ==========" >&2
    echo "URL: $url" >&2

    if ! parse_url "$url"; then
        echo '{"error": "URL解析失败", "url": "'"$url"'"}'
        return
    fi

    echo "  组织ID: $ORGANIZATION_ID" >&2
    echo "  项目路径: $PROJECT_PATH" >&2
    echo "  MR ID: $LOCAL_ID" >&2

    local repo_id
    repo_id=$(get_repository_id "$ORGANIZATION_ID" "$PATH_WITH_NAMESPACE")
    if [ $? -ne 0 ] || [ -z "$repo_id" ]; then
        echo '{"error": "获取仓库ID失败", "url": "'"$url"'"}'
        return
    fi

    # 获取MR详情
    local mr_detail
    mr_detail=$(get_mr_detail "$ORGANIZATION_ID" "$repo_id" "$LOCAL_ID")
    if [ -z "$mr_detail" ]; then
        echo '{"error": "获取MR详情失败", "url": "'"$url"'"}'
        return
    fi

    # 解析结果字段
    local result=$(echo "$mr_detail" | jq '.result // .' 2>/dev/null)

    # 提取关键信息
    local source_branch=$(echo "$result" | jq -r '.sourceBranch // empty' 2>/dev/null)
    local target_branch=$(echo "$result" | jq -r '.targetBranch // empty' 2>/dev/null)
    local mr_title=$(echo "$result" | jq -r '.title // empty' 2>/dev/null)
    local mr_status=$(echo "$result" | jq -r '.status // empty' 2>/dev/null)
    local mr_description=$(echo "$result" | jq -r '.description // empty' 2>/dev/null)
    local create_time=$(echo "$result" | jq -r '.createTime // empty' 2>/dev/null)
    local update_time=$(echo "$result" | jq -r '.updateTime // empty' 2>/dev/null)
    local mr_biz_id=$(echo "$result" | jq -r '.mrBizId // empty' 2>/dev/null)
    local source_project_id=$(echo "$result" | jq -r '.sourceProjectId // empty' 2>/dev/null)
    local target_project_id=$(echo "$result" | jq -r '.targetProjectId // empty' 2>/dev/null)
    local web_url=$(echo "$result" | jq -r '.webUrl // empty' 2>/dev/null)
    local detail_url=$(echo "$result" | jq -r '.detailUrl // empty' 2>/dev/null)

    if [ -z "$source_branch" ] || [ "$source_branch" == "null" ]; then
        echo '{"error": "未能获取源分支信息", "url": "'"$url"'", "response": '"$mr_detail"'}'
        return
    fi

    # 输出关键信息到 stderr
    echo "  标题: $mr_title" >&2
    echo "  状态: $mr_status" >&2
    echo "  源分支: $source_branch" >&2
    echo "  目标分支: $target_branch" >&2

    # 获取MR最新版本
    local latest_patchset
    latest_patchset=$(get_mr_latest_patchset "$ORGANIZATION_ID" "$repo_id" "$LOCAL_ID")

    # 获取MR评论信息
    local comments_info
    comments_info=$(get_mr_comments_info "$ORGANIZATION_ID" "$repo_id" "$LOCAL_ID")
    echo "================================" >&2

    local recent_comments=$(echo "$comments_info" | jq '.recentComments // []' 2>/dev/null)
    local comments_file=$(echo "$comments_info" | jq -r '.allCommentsFile // ""' 2>/dev/null)

    # 构建简化的输出 JSON
    jq -n \
        --arg url "$url" \
        --arg orgId "$ORGANIZATION_ID" \
        --arg repoId "$repo_id" \
        --argjson localId "$LOCAL_ID" \
        --arg mrBizId "$mr_biz_id" \
        --arg title "$mr_title" \
        --arg description "$mr_description" \
        --arg status "$mr_status" \
        --arg sourceBranch "$source_branch" \
        --arg targetBranch "$target_branch" \
        --arg sourceProjectId "$source_project_id" \
        --arg targetProjectId "$target_project_id" \
        --arg createTime "$create_time" \
        --arg updateTime "$update_time" \
        --arg webUrl "$web_url" \
        --arg detailUrl "$detail_url" \
        --argjson latestPatchset "$latest_patchset" \
        --argjson recentComments "$recent_comments" \
        --arg allCommentsFile "$comments_file" \
        '{
          url: $url,
          organizationId: $orgId,
          repositoryId: $repoId,
          localId: $localId,
          mrBizId: $mrBizId,
          title: $title,
          description: $description,
          status: $status,
          sourceBranch: $sourceBranch,
          targetBranch: $targetBranch,
          sourceProjectId: $sourceProjectId,
          targetProjectId: $targetProjectId,
          createTime: $createTime,
          updateTime: $updateTime,
          webUrl: $webUrl,
          detailUrl: $detailUrl,
          latestPatchset: $latestPatchset,
          recentComments: $recentComments,
          allCommentsFile: $allCommentsFile
        }'
}

# 主流程
main() {
    # 将逗号分隔的 URL 转换为数组
    IFS=',' read -ra URL_ARRAY <<< "$MR_URLS"

    local url_count=${#URL_ARRAY[@]}
    echo "共 $url_count 个 MR 链接待处理" >&2

    # 收集所有结果
    local results=()
    local index=1

    for url in "${URL_ARRAY[@]}"; do
        # 去除首尾空格
        url=$(echo "$url" | xargs)
        if [ -n "$url" ]; then
            local result=$(process_single_url "$url" "$index")
            results+=("$result")
            ((index++))
        fi
    done

    echo "" >&2
    echo "========== 处理完成 ==========" >&2
    echo "成功处理 $((index-1)) 个 MR" >&2

    # 如果只有一个 URL，直接输出对象；否则输出数组
    if [ ${#results[@]} -eq 1 ]; then
        echo "${results[0]}"
    else
        # 将结果合并为 JSON 数组
        printf '%s\n' "${results[@]}" | jq -s '.'
    fi
}

main
