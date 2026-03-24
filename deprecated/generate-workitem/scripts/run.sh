#!/bin/bash
# generate-workitem - 云效工作项批量创建
# 功能：从JSON创建云效子工作项，支持stdin输入和文件输入
# 用法：
#   echo '[...]' | bash run.sh <parent_id> -
#   bash run.sh <parent_id> tasks.json

set -euo pipefail

# ==================== 配置区 ====================
ORGANIZATION_ID="6189f099041d450d2c253abc"
PROJECT_ID="a41d2acc436b9755f11b79d3d4"
API_DOMAIN="openapi-rdc.aliyuncs.com"
YUNXIAO_TOKEN="${YUNXIAO_TOKEN:-pt-6Bns1WU4jWZqx9NetOcgqxII_f12f7c45-8941-4888-ba86-131fb9234a34}"

# ==================== 工具函数 ====================

# 调用云效 API
call_yunxiao_api() {
    local method="$1"
    local path="$2"
    local data="${3:-}"
    
    local url="https://${API_DOMAIN}${path}"
    
    if [ "$method" = "GET" ]; then
        curl -s -X GET "$url" \
            -H "x-yunxiao-token: ${YUNXIAO_TOKEN}" \
            -H "Content-Type: application/json"
    else
        curl -s -X "$method" "$url" \
            -H "x-yunxiao-token: ${YUNXIAO_TOKEN}" \
            -H "Content-Type: application/json" \
            -d "$data"
    fi
}

# 获取工作项详情
get_workitem_detail() {
    local workitem_id="$1"
    local path="/oapi/v1/projex/organizations/${ORGANIZATION_ID}/workitems/${workitem_id}"
    
    call_yunxiao_api "GET" "$path"
}

# 从本地缓存读取项目成员列表
get_cached_members() {
    local script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
    local members_file="${script_dir}/members.json"
    
    if [ ! -f "$members_file" ]; then
        echo "❌ 错误：成员缓存文件不存在: $members_file" >&2
        echo "请先运行以下命令获取成员列表：" >&2
        echo "curl -s \"https://openapi-rdc.aliyuncs.com/oapi/v1/projex/organizations/${ORGANIZATION_ID}/projects/${PROJECT_ID}/members\" \\" >&2
        echo "  -H \"x-yunxiao-token: \${YUNXIAO_TOKEN}\" \\" >&2
        echo "  -H \"Content-Type: application/json\" > $members_file" >&2
        exit 1
    fi
    
    cat "$members_file"
}

# 获取工作项类型列表
get_workitem_types() {
    local category="${1:-Task}"
    local path="/oapi/v1/projex/organizations/${ORGANIZATION_ID}/projects/${PROJECT_ID}/workitemTypes?category=${category}"
    
    call_yunxiao_api "GET" "$path"
}

# 根据姓名查找 userId
find_user_id_by_name() {
    local name="$1"
    local members_json="$2"
    
    local user_id=""
    
    # 精确匹配 userName 字段
    user_id=$(echo "$members_json" | jq -r --arg name "$name" '
        .[]? | 
        select(.userName == $name) | 
        .userId
    ' 2>/dev/null | head -n 1)
    
    # 备用：匹配 name 字段
    if [ -z "$user_id" ] || [ "$user_id" = "null" ]; then
        user_id=$(echo "$members_json" | jq -r --arg name "$name" '
            .[]? | 
            select(.name == $name) | 
            .userId
        ' 2>/dev/null | head -n 1)
    fi
    
    echo "$user_id"
}

# 日期转换为云效格式
# 输入格式：MM.DD 或 YYYY-MM-DD
# 输出：YYYY-MM-DD
date_to_yunxiao_format() {
    local date_str="$1"
    local year=$(date +%Y)
    
    # 如果是 MM.DD 格式，转换为 YYYY-MM-DD
    if [[ "$date_str" =~ ^([0-9]{2})\.([0-9]{2})$ ]]; then
        local month="${BASH_REMATCH[1]}"
        local day="${BASH_REMATCH[2]}"
        echo "${year}-${month}-${day}"
    elif [[ "$date_str" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
        # 已经是 YYYY-MM-DD 格式
        echo "$date_str"
    else
        echo ""
    fi
}

# 创建工作项
create_workitem() {
    local space_id="$1"
    local workitem_type_id="$2"
    local subject="$3"
    local assigned_to="$4"
    local parent_id="$5"
    local description="$6"
    local start_date="$7"  # 格式: YYYY-MM-DD
    local end_date="$8"    # 格式: YYYY-MM-DD
    
    local path="/oapi/v1/projex/organizations/${ORGANIZATION_ID}/workitems"
    
    # 构建 customFieldValues
    # 79: 计划开始时间
    # 80: 计划结束时间
    # 101586: 预计工时
    local custom_fields="{}"
    
    # 预计工时默认设置为100
    local estimated_hours="100"
    custom_fields=$(echo "$custom_fields" | jq --arg val "$estimated_hours" '. + {"101586": $val}')
    
    if [ -n "$start_date" ] && [ "$start_date" != "null" ]; then
        custom_fields=$(echo "$custom_fields" | jq --arg val "${start_date} 00:00:00" '. + {"79": $val}')
    fi
    
    if [ -n "$end_date" ] && [ "$end_date" != "null" ]; then
        custom_fields=$(echo "$custom_fields" | jq --arg val "${end_date} 00:00:00" '. + {"80": $val}')
    fi
    
    # 构建请求数据
    local data=$(jq -n \
        --arg spaceId "$space_id" \
        --arg workitemTypeId "$workitem_type_id" \
        --arg subject "$subject" \
        --arg assignedTo "$assigned_to" \
        --arg parentId "$parent_id" \
        --arg description "$description" \
        --argjson customFields "$custom_fields" \
        '{
            spaceId: $spaceId,
            workitemTypeId: $workitemTypeId,
            subject: $subject,
            assignedTo: $assignedTo,
            parentId: $parentId,
            description: $description,
            customFieldValues: $customFields
        }')
    
    call_yunxiao_api "POST" "$path" "$data"
}

# ==================== 主逻辑 ====================

main() {
    # 检查参数
    if [ $# -lt 1 ]; then
        echo "❌ 错误：缺少参数" >&2
        echo "用法: $0 <parent_workitem_id> [tasks.json|-]" >&2
        echo "" >&2
        echo "参数说明：" >&2
        echo "  - 如果提供文件名：从文件读取JSON" >&2
        echo "  - 如果使用 - 或省略：从stdin读取JSON" >&2
        echo "" >&2
        echo "tasks.json 格式示例：" >&2
        echo '[' >&2
        echo '  {' >&2
        echo '    "taskName": "后端开发",' >&2
        echo '    "assignee": "缪庆军",' >&2
        echo '    "startDate": "01.13",' >&2
        echo '    "endDate": "01.14",' >&2
        echo '    "description": "可选的任务描述"' >&2
        echo '  }' >&2
        echo ']' >&2
        echo "" >&2
        echo "示例：" >&2
        echo "  echo '[{\"taskName\":\"测试\"}]' | $0 <parent_id> -" >&2
        echo "  $0 <parent_id> tasks.json" >&2
        exit 1
    fi
    
    local parent_workitem_id="$1"
    local tasks_json=""
    
    # 读取 JSON（支持stdin或文件）
    if [ $# -eq 1 ] || [ "$2" = "-" ]; then
        # 从 stdin 读取
        tasks_json=$(cat)
    else
        # 从文件读取
        local tasks_json_file="$2"
        if [ ! -f "$tasks_json_file" ]; then
            echo "❌ 错误：文件不存在: $tasks_json_file" >&2
            exit 1
        fi
        tasks_json=$(cat "$tasks_json_file")
    fi
    
    # 验证 JSON 格式
    if ! echo "$tasks_json" | jq empty 2>/dev/null; then
        echo "❌ 错误：无效的 JSON 格式" >&2
        exit 1
    fi
    
    echo "📋 正在获取父工作项详情: $parent_workitem_id" >&2
    
    # 获取父工作项详情
    local parent_detail=$(get_workitem_detail "$parent_workitem_id")
    
    local parent_subject=$(echo "$parent_detail" | jq -r '.subject // ""')
    local parent_serial=$(echo "$parent_detail" | jq -r '.serialNumber // ""')
    local space_id=$(echo "$parent_detail" | jq -r '.space.id // .space // ""')
    
    echo "📋 父工作项: $parent_serial - $parent_subject" >&2
    
    # 从本地缓存读取项目成员列表
    echo "👥 正在加载成员信息..." >&2
    local members=$(get_cached_members)
    
    # 获取工作项类型
    echo "📝 正在获取工作项类型..." >&2
    local workitem_types=$(get_workitem_types "Task")
    local task_type_id=$(echo "$workitem_types" | jq -r '.[0].id')
    
    if [ -z "$task_type_id" ] || [ "$task_type_id" = "null" ]; then
        echo "❌ 错误：未找到'任务'类型的工作项" >&2
        exit 1
    fi
    
    echo "✅ 工作项类型 ID: $task_type_id" >&2
    
    # 解析任务数量
    local task_count=$(echo "$tasks_json" | jq 'length')
    echo "📝 准备创建 $task_count 个任务" >&2
    echo "" >&2
    
    # 批量创建工作项
    local created_workitems="[]"
    local success_count=0
    local failed_count=0
    
    for i in $(seq 0 $((task_count - 1))); do
        local task=$(echo "$tasks_json" | jq ".[$i]")
        local task_name=$(echo "$task" | jq -r '.taskName // .subject // ""')
        local assignee_name=$(echo "$task" | jq -r '.assignee // ""')
        local start_date=$(echo "$task" | jq -r '.startDate // ""')
        local end_date=$(echo "$task" | jq -r '.endDate // ""')
        local task_desc=$(echo "$task" | jq -r '.description // ""')
        
        echo "  📌 创建任务 $((i+1))/$task_count: $task_name" >&2
        
        # 查找负责人 userId
        local user_id=""
        if [ -n "$assignee_name" ] && [ "$assignee_name" != "null" ]; then
            user_id=$(find_user_id_by_name "$assignee_name" "$members")
            
            if [ -z "$user_id" ] || [ "$user_id" = "null" ]; then
                echo "    ⚠️  警告：未找到用户 '$assignee_name'，任务将不分配负责人" >&2
                user_id=""
            else
                echo "    👤 负责人: $assignee_name ($user_id)" >&2
            fi
        fi
        
        # 转换日期格式
        local start_date_formatted=""
        local end_date_formatted=""
        
        if [ -n "$start_date" ] && [ "$start_date" != "null" ]; then
            start_date_formatted=$(date_to_yunxiao_format "$start_date")
            if [ -z "$start_date_formatted" ]; then
                echo "    ⚠️  警告：无法解析开始日期 '$start_date'" >&2
            else
                echo "    📅 开始日期: $start_date -> $start_date_formatted" >&2
            fi
        fi
        
        if [ -n "$end_date" ] && [ "$end_date" != "null" ]; then
            end_date_formatted=$(date_to_yunxiao_format "$end_date")
            if [ -z "$end_date_formatted" ]; then
                echo "    ⚠️  警告：无法解析结束日期 '$end_date'" >&2
            else
                echo "    📅 结束日期: $end_date -> $end_date_formatted" >&2
            fi
        fi
        
        # 构建描述
        # 获取上海时间（UTC+8）
        local shanghai_time=$(TZ='Asia/Shanghai' date '+%Y-%m-%d %H:%M:%S CST')
        
        local full_description="$task_desc"
        if [ -n "$full_description" ] && [ "$full_description" != "null" ]; then
            # 如果有自定义描述，添加到底部
            full_description="${full_description}

Created by generate-workitem skill at ${shanghai_time}, powered by Claude Code."
        else
            # 如果没有描述，只显示创建信息
            full_description="Created by generate-workitem skill at ${shanghai_time}, powered by Claude Code."
        fi
        
        # 构建完整的任务名称：父需求名称 - 任务名
        local full_task_name="${parent_subject} - ${task_name}"
        
        # 创建工作项
        local create_result=$(create_workitem "$space_id" "$task_type_id" "$full_task_name" "$user_id" "$parent_workitem_id" "$full_description" "$start_date_formatted" "$end_date_formatted")
        
        # 检查创建是否成功
        if echo "$create_result" | jq -e '.id' > /dev/null 2>&1; then
            local new_workitem_id=$(echo "$create_result" | jq -r '.id')
            local new_workitem_url="https://devops.aliyun.com/projex/project/${PROJECT_ID}/task#openWorkitemIdentifier=${new_workitem_id}"
            
            echo "    ✅ 创建成功: $new_workitem_id" >&2
            
            # 添加到结果列表
            created_workitems=$(echo "$created_workitems" | jq \
                --arg id "$new_workitem_id" \
                --arg subject "$full_task_name" \
                --arg assignedTo "$assignee_name" \
                --arg url "$new_workitem_url" \
                '. += [{
                    id: $id,
                    subject: $subject,
                    assignedTo: $assignedTo,
                    url: $url
                }]')
            
            success_count=$((success_count + 1))
        else
            echo "    ❌ 创建失败" >&2
            echo "$create_result" | jq '.' >&2
            failed_count=$((failed_count + 1))
        fi
        
        echo "" >&2
    done
    
    # 输出最终结果
    echo "✨ 批量创建完成！" >&2
    echo "  成功: $success_count" >&2
    echo "  失败: $failed_count" >&2
    echo "" >&2
    
    # 输出 JSON 结果
    jq -n \
        --arg parentId "$parent_workitem_id" \
        --arg parentSubject "$parent_subject" \
        --arg parentSerial "$parent_serial" \
        --argjson createdWorkitems "$created_workitems" \
        --arg total "$task_count" \
        --arg success "$success_count" \
        --arg failed "$failed_count" \
        '{
            parentWorkitem: {
                id: $parentId,
                subject: $parentSubject,
                serialNumber: $parentSerial
            },
            createdWorkitems: $createdWorkitems,
            summary: {
                total: ($total | tonumber),
                success: ($success | tonumber),
                failed: ($failed | tonumber)
            }
        }'
}

# 执行主函数
main "$@"
