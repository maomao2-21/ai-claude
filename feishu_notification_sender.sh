#!/bin/bash

# Repo 到飞书 Token 的映射表
# 格式: "repo_name:feishu_token"
# repo_name 为 URL 中 organization_id 后的两级路径，如 "xianmu-frontend/crm" 或 "tech/summerfarm-mall"

FRONTEND_TOKEN="e2bc6403-261e-48d3-a55b-5ed55811b897"
BACKEND_MALL_SAAS_TOKEN="56539f9f-668c-411e-852b-b576ad0bc665"
BACKEND_SUPPLIER_TOKEN="f43ebdc7-972a-4fad-88e7-a5dbfbce4949"


declare -a app_to_feishu_token_map=(
  # 前端
  "xianmu-frontend/crm:$FRONTEND_TOKEN"
  "xianmu-frontend/summerfarm:$FRONTEND_TOKEN"
  "xianmu-frontend/fe-manage:$FRONTEND_TOKEN"
  "xianmu-frontend/manage:$FRONTEND_TOKEN"
  "xianmu-frontend/h5-pda:$FRONTEND_TOKEN"
  "xianmu-frontend/cosfo:$FRONTEND_TOKEN"
  "xianmu-frontend/cosfo-admin:$FRONTEND_TOKEN"
  "xianmu-frontend/spm:$FRONTEND_TOKEN"
  "xianmu-frontend/tms:$FRONTEND_TOKEN"

  # 后端
  "tech/summerfarm-mall:$BACKEND_MALL_SAAS_TOKEN"
  "tech/summerfarm-manage:$BACKEND_MALL_SAAS_TOKEN,$BACKEND_SUPPLIER_TOKEN"
  "tech/sf-mall-manage:$BACKEND_MALL_SAAS_TOKEN,$BACKEND_SUPPLIER_TOKEN"
  "tech/sf-mall-engine:$BACKEND_MALL_SAAS_TOKEN"
  "tech/marketing-center:$BACKEND_MALL_SAAS_TOKEN"
  "tech/common-service:$BACKEND_MALL_SAAS_TOKEN,$BACKEND_SUPPLIER_TOKEN"
  "tech/xianmu-authentication:$BACKEND_MALL_SAAS_TOKEN"
  "tech/message-center:$BACKEND_MALL_SAAS_TOKEN"
  "cosfo-backend/cosfo-mall:$BACKEND_MALL_SAAS_TOKEN"
  "cosfo-backend/cosfo-manage:$BACKEND_MALL_SAAS_TOKEN"
  "cosfo-backend/cosfo-oms:$BACKEND_MALL_SAAS_TOKEN"
  "cosfo-backend/order-center:$BACKEND_MALL_SAAS_TOKEN"
  "cosfo-backend/item-center:$BACKEND_MALL_SAAS_TOKEN"
  "usercenter/xianmu-usercenter:$BACKEND_MALL_SAAS_TOKEN"
  
  # 供应链后端
  "tech/tms:$BACKEND_SUPPLIER_TOKEN"
  "tech/summerfarm-ofc:$BACKEND_SUPPLIER_TOKEN"
  "tech/summerfarm-crm:$BACKEND_SUPPLIER_TOKEN"
  "tech/scp-service:$BACKEND_SUPPLIER_TOKEN"
  "tech/summerfarm-wms:$BACKEND_SUPPLIER_TOKEN"
  "tech/summerfarm-wnc:$BACKEND_SUPPLIER_TOKEN"
  "tech/summerfarm-inventory-center:$BACKEND_SUPPLIER_TOKEN"
  "tech/bms-service:$BACKEND_SUPPLIER_TOKEN"
  "tech/pms-service:$BACKEND_SUPPLIER_TOKEN"
  "tech/goods-center:$BACKEND_SUPPLIER_TOKEN"
)

##
# 该脚本用于将 code_review 目录下的文件发送到飞书
# 需要设置 FEISHU_TOKEN 环境变量（作为默认 token）
# 可以通过 --cr_url 参数传入 CR 链接，脚本会提取 repo name 并使用对应的 token
# 该脚本会遍历 code_review 目录下的所有文件，如果文件行数大于 5 行，则发送到飞书
##

# 解析命令行参数
cr_url=""
while [[ $# -gt 0 ]]; do
  case $1 in
    --cr_url)
      cr_url="$2"
      shift 2
      ;;
    *)
      shift
      ;;
  esac
done

# 从 cr_url 提取 repo name 的函数
# URL 格式: https://codeup.aliyun.com/6189f099041d450d2c253abc/xianmu-frontend/crm/change/73
# 提取结果: xianmu-frontend/crm
extract_repo_name() {
  local url="$1"
  # 从 URL 中提取 organization_id 后的两级路径
  # 匹配模式: /组织ID/第一级/第二级/change/...
  echo "$url" | sed -E 's|.*/[a-f0-9]+/([^/]+/[^/]+)/change/.*|\1|'
}

# 根据 repo name 获取对应的飞书 token
get_feishu_token_for_repo() {
  local repo_name="$1"
  for mapping in "${app_to_feishu_token_map[@]}"; do
    local key="${mapping%%:*}"
    local value="${mapping#*:}"
    if [[ "$key" == "$repo_name" ]]; then
      echo "$value"
      return
    fi
  done
  # 未找到映射，返回空字符串
  echo ""
}

# 提取第一个 repo name（用于确定使用哪个 token）
# 如果 cr_url 包含多个 URL（逗号分隔），使用第一个
REPO_NAME=""
EFFECTIVE_TOKEN=""
if [[ -n "$cr_url" ]]; then
  first_url="${cr_url%%,*}"
  REPO_NAME=$(extract_repo_name "$first_url")
  echo "检测到 repo name: $REPO_NAME"
  
  EFFECTIVE_TOKEN=$(get_feishu_token_for_repo "$REPO_NAME")
  if [[ -n "$EFFECTIVE_TOKEN" ]]; then
    echo "使用映射表中的飞书 Token (repo: $REPO_NAME)"
  else
    echo "未找到 repo '$REPO_NAME' 的映射，使用环境变量 FEISHU_TOKEN"
    EFFECTIVE_TOKEN="$FEISHU_TOKEN"
  fi
else
  EFFECTIVE_TOKEN="$FEISHU_TOKEN"
fi

# 检查 Token
if [ -z "$EFFECTIVE_TOKEN" ]; then
  echo "Error: 无法确定飞书 Token。请设置 FEISHU_TOKEN 环境变量或在 app_to_feishu_token_map 中配置映射。"
  exit 1
fi

# 解析 Token 列表（支持逗号分隔）
IFS=',' read -ra TOKEN_ARRAY <<< "$EFFECTIVE_TOKEN"
TOKEN_COUNT=${#TOKEN_ARRAY[@]}
echo "加载了 $TOKEN_COUNT 个飞书 Token，将对每个 Token 进行广播发送。"

find ./code_review/ -maxdepth 1 -type f -name "mr_*_review.md" | while read -r file; do
    # 检查行数
    LINE_COUNT=$(wc -l < "$file")
    if [ "$LINE_COUNT" -lt 5 ]; then
        echo "跳过文件: $file (仅 $LINE_COUNT 行)"
        continue
    fi

    # 1. 获取标题 (取第一行 -> 使用 sed 去除开头的 # 和空格)
    # 逻辑解释：
    # ^       : 匹配行首
    # [#[:space:]]* : 匹配任意数量的 # 号或空格
    # //      : 替换为空字符串
    FILE_FIRST_LINE=$(head -n 1 "$file" | sed 's/^[#[:space:]]*//')
    
    # 获取环境变量，如果为空则默认为空字符串
    EXECUTOR="${BUILD_EXECUTOR:-}"
    SOURCE_NAME="${CI_SOURCE_NAME_1:-}"
    REMARK="${BUILD_REMARK:-}"
    
    # 构建标题前缀（如果有环境变量值则添加逗号分隔）
    PREFIX=""
    if [ -n "$EXECUTOR" ] || [ -n "$SOURCE_NAME" ] || [ -n "$REMARK" ]; then
        PREFIX="${EXECUTOR} ${SOURCE_NAME} ${REMARK}，"
    fi
    
    TITLE="${PREFIX}${FILE_FIRST_LINE}"

    # 2. 获取内容
    CONTENT=$(cat "$file")

    # 3. 生成时间戳
    TIMESTAMP=$(date "+%Y-%m-%d %H:%M")

    # 4. 构建 JSON (jq)
    JSON_PAYLOAD=$(jq -n \
                  --arg title "**$TITLE**" \
                  --arg content "$CONTENT" \
                  --arg timestamp "> 数据生成于: $TIMESTAMP" \
                  '{
                    msg_type: "interactive",
                    card: {
                      schema: "2.0",
                      header: {
                        template: "blue",
                        title: {
                          content: $title,
                          tag: "lark_md"
                        }
                      },
                      body: {
                        elements: [
                          {
                            tag: "markdown",
                            content: $content
                          },
                          {
                            tag: "markdown",
                            content: ($timestamp + "\n> ")
                          }
                        ]
                      }
                    }
                  }')

    # 5. 遍历所有 Token 进行发送
    for CURRENT_TOKEN in "${TOKEN_ARRAY[@]}"; do
        # 去除 Token 前后空格（如果有）
        CURRENT_TOKEN=$(echo "$CURRENT_TOKEN" | xargs)
        
        if [ -z "$CURRENT_TOKEN" ]; then
            continue
        fi

        curl -s -X POST "https://open.feishu.cn/open-apis/bot/v2/hook/${CURRENT_TOKEN}" \
             -H "Content-Type: application/json" \
             -d "$JSON_PAYLOAD"

        echo -e "\n发送成功: $file (标题: $TITLE) [使用 Token: ...${CURRENT_TOKEN: -6}]"
    done
done