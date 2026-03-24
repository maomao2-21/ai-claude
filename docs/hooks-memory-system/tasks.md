# Hooks Memory System - 开发任务列表

## 任务概览

| 任务组 | 任务 ID | 任务名称 | 优先级 | 依赖 | 负责文件 |
|--------|---------|----------|--------|------|----------|
| A | A1 | 创建目录结构 | P0 | - | claude/hooks/memory/ |
| A | A2 | 实现主脚本 memory-hook.sh | P0 | A1 | claude/hooks/memory/memory-hook.sh |
| A | A3 | 创建示例配置文件 | P0 | A1 | claude/hooks/memory/settings.json |
| A | A4 | 编写 README 文档 | P1 | A2-A3 | claude/hooks/memory/README.md |
| B | B1 | 集成测试：PreCompact 触发 | P0 | A1-A3 | - |
| B | B2 | 集成测试：SessionEnd 触发 | P0 | A1-A3 | - |
| B | B3 | 集成测试：异步执行验证 | P1 | A1-A3 | - |

## 任务分组说明

### 分组 A：核心实现（串行执行）
所有实现任务在同一目录下，需要串行执行。

### 分组 B：集成测试（依赖分组 A 完成后执行）
测试任务依赖实现完成，需要在分组 A 之后执行。

---

## 详细任务描述

### A1: 创建目录结构

**描述**：创建 memory hook 所需的目录结构

**执行步骤**：
```bash
mkdir -p claude/hooks/memory
```

**验收标准**：
- 目录 `claude/hooks/memory/` 存在

---

### A2: 实现主脚本 memory-hook.sh

**描述**：创建 Hook 主脚本，完整实现 memory 提取、LLM 调用、存储功能

**文件路径**：`claude/hooks/memory/memory-hook.sh`

**功能要求**：

1. **输入解析**：
   - 从 stdin 读取 JSON 输入
   - 使用 jq 解析 `transcript_path`, `session_id`, `cwd`, `hook_event_name`

2. **Transcript 读取**：
   - 读取 JSONL 格式的 transcript 文件
   - 提取 user 和 assistant 消息
   - 限制发送给 LLM 的字符数（100000）

3. **LLM 调用**：
   - 使用 curl 调用 OpenAI 兼容 API
   - 支持环境变量配置：`MEMORY_LLM_API_BASE`, `MEMORY_LLM_API_KEY`, `MEMORY_LLM_MODEL`
   - 请求 JSON 格式响应

4. **Memory 存储**：
   - 写入每日 memory 文件：`{cwd}/.claude/memory/memory-{yyyyMMdd}.md`
   - 合并到主 memory 文件：`{cwd}/.claude/memory/memory.md`
   - 实现去重逻辑
   - 限制主 memory 文件最大 1000 行

5. **错误处理**：
   - 所有错误静默退出（exit 0）
   - 记录日志到 `~/.claude/logs/memory-hook.log`

**代码框架**：
```bash
#!/bin/bash
# Memory Hook - 基于 Claude Code Hooks 的 Memory 系统
# 触发事件: PreCompact, SessionEnd

set -e

# ============================================================================
# 配置
# ============================================================================
MAX_MEMORY_LINES=1000
MAX_TRANSCRIPT_CHARS=100000
LOG_FILE="$HOME/.claude/logs/memory-hook.log"

# ============================================================================
# 日志函数
# ============================================================================
log() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] $*" >> "$LOG_FILE"
}

log_error() {
    log "ERROR: $*"
}

# ============================================================================
# 解析输入
# ============================================================================
parse_input() {
    INPUT=$(cat)
    TRANSCRIPT_PATH=$(echo "$INPUT" | jq -r '.transcript_path // empty')
    SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty')
    CWD=$(echo "$INPUT" | jq -r '.cwd // empty')
    EVENT_NAME=$(echo "$INPUT" | jq -r '.hook_event_name // empty')

    # 验证必需字段
    if [ -z "$TRANSCRIPT_PATH" ] || [ -z "$CWD" ]; then
        log_error "Missing required fields: transcript_path or cwd"
        exit 0
    fi

    if [ ! -f "$TRANSCRIPT_PATH" ]; then
        log_error "Transcript file not found: $TRANSCRIPT_PATH"
        exit 0
    fi
}

# ============================================================================
# 读取 Transcript
# ============================================================================
read_transcript() {
    # 提取 user 和 assistant 消息，限制字符数
    CONVERSATION=$(jq -s '
        [.[] | select(.type == "user" or .type == "assistant")] |
        map(
            if .type == "user" then
                "User: " + (.message // .content // "")
            else
                "Assistant: " + (.message // .content // "")
            end
        ) |
        join("\n\n")
    ' "$TRANSCRIPT_PATH" 2>/dev/null | head -c "$MAX_TRANSCRIPT_CHARS")

    if [ -z "$CONVERSATION" ]; then
        log "No conversation found in transcript"
        exit 0
    fi
}

# ============================================================================
# 调用 LLM
# ============================================================================
call_llm() {
    local api_base="${MEMORY_LLM_API_BASE:-https://api.openai.com/v1}"
    local api_key="${MEMORY_LLM_API_KEY}"
    local model="${MEMORY_LLM_MODEL:-gpt-4o-mini}"

    if [ -z "$api_key" ]; then
        log_error "MEMORY_LLM_API_KEY not set"
        exit 0
    fi

    # 构造 prompt
    local prompt="你是一个 AI 助手行为分析专家。请分析以下 Claude Code session 的对话记录，提取：

1. **用户偏好**：
   - 用户使用指令性语言（如\"请不要\"、\"请一定要\"、\"请确保\"、\"always\"、\"never\"）表达的偏好
   - 用户对某些做法表示不满或纠正的内容
   - 用户强调的工作方式或代码风格

2. **采纳结果**：
   - Claude 提出的建议/方案被用户接受的内容
   - Claude 编写的代码被用户保留的内容
   - 用户明确表示满意或同意的内容

请以 JSON 格式输出：
{
  \"preferences\": [
    {\"category\": \"code_style|workflow|communication|other\", \"content\": \"具体偏好描述\"}
  ],
  \"adoptions\": [
    {\"category\": \"code|design|suggestion|other\", \"content\": \"被采纳的内容描述\"}
  ],
  \"should_save\": true
}

如果没有发现有价值的偏好或采纳结果，设置 should_save 为 false。

--- 对话记录开始 ---
$CONVERSATION
--- 对话记录结束 ---"

    # 构造请求
    local request_body=$(jq -n \
        --arg model "$model" \
        --arg content "$prompt" \
        '{
            model: $model,
            messages: [{role: "user", content: $content}],
            response_format: {type: "json_object"}
        }')

    # 调用 API
    LLM_RESPONSE=$(curl -s -X POST "${api_base}/chat/completions" \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer ${api_key}" \
        -d "$request_body" \
        --max-time 60)

    if [ -z "$LLM_RESPONSE" ]; then
        log_error "Empty response from LLM API"
        exit 0
    fi

    # 解析响应
    MEMORY_JSON=$(echo "$LLM_RESPONSE" | jq -r '.choices[0].message.content // empty')

    if [ -z "$MEMORY_JSON" ]; then
        log_error "Failed to parse LLM response: $LLM_RESPONSE"
        exit 0
    fi

    # 检查 should_save
    local should_save=$(echo "$MEMORY_JSON" | jq -r '.should_save // false')
    if [ "$should_save" != "true" ]; then
        log "No valuable memory to save"
        exit 0
    fi
}

# ============================================================================
# 写入每日 Memory
# ============================================================================
write_daily_memory() {
    local today=$(date '+%Y%m%d')
    local memory_dir="$CWD/.claude/memory"
    local daily_file="$memory_dir/memory-$today.md"

    # 创建目录
    mkdir -p "$memory_dir"

    # 生成每日 memory 内容
    local date_display=$(date '+%Y-%m-%d')

    {
        echo "# Memory - $date_display"
        echo ""
        echo "## 用户偏好"
        echo ""
        echo "$MEMORY_JSON" | jq -r '
            .preferences // [] |
            group_by(.category) |
            .[] |
            "### " + .[0].category + "\n" +
            ([.[] | "- " + .content] | join("\n")) + "\n"
        '
        echo "## 项目决策"
        echo ""
        echo "$MEMORY_JSON" | jq -r '
            .adoptions // [] |
            group_by(.category) |
            .[] |
            "### " + .[0].category + "\n" +
            ([.[] | "- " + .content] | join("\n")) + "\n"
        '
    } >> "$daily_file"

    log "Written daily memory to $daily_file"
    DAILY_FILE="$daily_file"
}

# ============================================================================
# 合并到主 Memory
# ============================================================================
merge_memory() {
    local memory_dir="$CWD/.claude/memory"
    local main_file="$memory_dir/memory.md"
    local today=$(date '+%Y-%m-%d')

    # 如果主文件不存在，创建初始文件
    if [ ! -f "$main_file" ]; then
        {
            echo "# Project Memory"
            echo ""
            echo "> 此文件由 Claude Code Memory Hook 自动生成和更新。"
            echo "> 记录用户偏好和项目决策，帮助 Claude 更好地理解用户需求。"
            echo "> 最大行数限制：${MAX_MEMORY_LINES} 行"
            echo ""
            echo "## 用户偏好"
            echo ""
            echo "## 项目决策"
            echo ""
        } > "$main_file"
    fi

    # 追加新内容（带日期标记）
    {
        echo ""
        echo "<!-- $today -->"
        echo "$MEMORY_JSON" | jq -r '
            .preferences // [] | .[] |
            "- [偏好/" + .category + "] " + .content + " (" + "'"$today"'" + ")"
        '
        echo "$MEMORY_JSON" | jq -r '
            .adoptions // [] | .[] |
            "- [决策/" + .category + "] " + .content + " (" + "'"$today"'" + ")"
        '
    } >> "$main_file"

    # 限制行数
    trim_memory "$main_file"

    log "Merged memory to $main_file"
}

# ============================================================================
# 限制 Memory 行数
# ============================================================================
trim_memory() {
    local file="$1"
    local current_lines=$(wc -l < "$file")

    if [ "$current_lines" -gt "$MAX_MEMORY_LINES" ]; then
        # 保留头部（标题和说明，约 10 行）+ 最新内容
        local keep_lines=$((MAX_MEMORY_LINES - 10))
        {
            head -n 10 "$file"
            tail -n "$keep_lines" "$file"
        } > "$file.tmp"
        mv "$file.tmp" "$file"
        log "Trimmed memory file to $MAX_MEMORY_LINES lines"
    fi
}

# ============================================================================
# 主函数
# ============================================================================
main() {
    # 确保日志目录存在
    mkdir -p "$(dirname "$LOG_FILE")"

    log "Memory hook triggered"

    parse_input
    log "Event: $EVENT_NAME, Transcript: $TRANSCRIPT_PATH, CWD: $CWD"

    read_transcript
    log "Extracted conversation (${#CONVERSATION} chars)"

    call_llm
    log "LLM response received"

    write_daily_memory
    merge_memory

    log "Memory hook completed successfully"
}

# 执行主函数，捕获所有错误
main 2>&1 || {
    log_error "Hook failed with error"
    exit 0  # 始终返回 0，不阻塞 Claude Code
}

exit 0
```

**验收标准**：
- 脚本存在且有执行权限 (`chmod +x`)
- 能正确解析 JSON 输入
- 能正确调用 LLM API（使用 curl）
- 能正确写入每日 memory 文件
- 能正确合并到主 memory 文件
- 主 memory 文件不超过 1000 行
- 错误时静默退出不影响主流程

---

### A3: 创建示例配置文件

**描述**：创建 hooks 配置示例文件，用户需将其合并到自己的 settings.json

**文件路径**：`claude/hooks/memory/settings.json`

**内容**：
```json
{
  "_comment": "将此配置合并到 ~/.claude/settings.json 或 .claude/settings.json",
  "hooks": {
    "PreCompact": [
      {
        "matcher": "*",
        "hooks": [
          {
            "type": "command",
            "command": "\"$CLAUDE_PROJECT_DIR\"/claude/hooks/memory/memory-hook.sh",
            "async": true,
            "timeout": 120,
            "statusMessage": "Updating project memory..."
          }
        ]
      }
    ],
    "SessionEnd": [
      {
        "matcher": "*",
        "hooks": [
          {
            "type": "command",
            "command": "\"$CLAUDE_PROJECT_DIR\"/claude/hooks/memory/memory-hook.sh",
            "async": true,
            "timeout": 120
          }
        ]
      }
    ]
  }
}
```

**验收标准**：
- JSON 格式正确
- 配置项完整
- async 设置为 true

---

### A4: 编写 README 文档

**描述**：编写 memory hook 的使用说明文档

**文件路径**：`claude/hooks/memory/README.md`

**内容要求**：
1. 功能介绍
2. 依赖说明（jq, curl）
3. 安装步骤
4. 环境变量配置说明
5. Memory 文件结构说明
6. 使用示例
7. 故障排除

**验收标准**：
- 文档完整且清晰
- 配置步骤可操作

---

### B1: 集成测试 - PreCompact 触发

**描述**：验证 PreCompact 事件能正确触发 memory hook

**测试步骤**：
1. 设置环境变量 `MEMORY_LLM_API_KEY`
2. 将 hooks 配置合并到 settings.json
3. 启动 Claude Code session
4. 进行一些对话，明确表达偏好（如"请不要添加注释"）
5. 执行 `/compact` 命令
6. 检查 `.claude/memory/` 目录下的文件

**验收标准**：
- Hook 被触发（检查日志）
- `memory-{yyyyMMdd}.md` 文件生成
- `memory.md` 文件生成/更新
- 偏好被正确提取

---

### B2: 集成测试 - SessionEnd 触发

**描述**：验证 SessionEnd 事件能正确触发 memory hook

**测试步骤**：
1. 设置环境变量 `MEMORY_LLM_API_KEY`
2. 将 hooks 配置合并到 settings.json
3. 启动 Claude Code session
4. 进行一些对话
5. 正常退出 Claude Code（Ctrl+C 或 exit）
6. 检查 `.claude/memory/` 目录下的文件

**验收标准**：
- Hook 被触发（检查日志）
- Memory 文件被更新

---

### B3: 集成测试 - 异步执行验证

**描述**：验证 hook 的异步执行不阻塞 Claude Code

**测试步骤**：
1. 在 memory-hook.sh 开头添加 `sleep 10` 模拟长时间执行
2. 触发 hook（执行 /compact）
3. 观察 Claude Code 是否立即响应（应该不等待）
4. 10 秒后检查 memory 文件是否生成

**验收标准**：
- Claude Code 不等待 hook 完成
- Hook 在后台完成执行

---

## 执行计划

```
Phase 1: 核心实现（分组 A，串行执行）
├── A1: 创建目录结构
├── A2: 实现 memory-hook.sh
├── A3: 创建 settings.json
└── A4: 编写 README.md

Phase 2: 集成测试（分组 B，依赖 A 完成）
├── B1: PreCompact 触发测试
├── B2: SessionEnd 触发测试
└── B3: 异步执行验证
```

## 依赖关系图

```
A1 ─┬─> A2 ─┬─> A4 ─> B1
    │       │         ├─> B2
    └─> A3 ─┘         └─> B3
```
