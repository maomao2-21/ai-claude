# Hooks Memory System - 技术方案

## 1. 功能描述

### 1.1 概述

基于 Claude Code Hooks 机制实现的 Memory 系统，通过监听 `PreCompact` 和 `SessionEnd` 事件，自动读取当前 session 的 transcript（对话记录），利用 LLM 总结并提炼用户偏好和关键决策，持久化存储为项目级别的 memory 文件。

### 1.2 核心功能

1. **偏好提取**：识别用户在 session 中表达的偏好
   - 指令性描述：如"请不要"、"请一定要"、"请确保"等
   - 否定性反馈：如"这样不好"、"不要这样做"
   - 肯定性反馈：如"很好"、"继续这样做"

2. **采纳结果追踪**：识别 Claude 的产出是否被用户采纳
   - 代码修改后未被用户撤销 → 采纳
   - 方案建议被用户接受并执行 → 采纳
   - 用户明确表示同意/满意 → 采纳

3. **Memory 持久化**：将提炼的内容保存到项目级 memory 文件
   - 每日 memory 文件：`.claude/memory/memory-{yyyyMMdd}.md`
   - 主 memory 文件：`.claude/memory/memory.md`（合并所有每日记录，限制 1000 行）
   - 支持增量更新，避免重复
   - 按类别组织（偏好、决策、代码风格等）

## 2. 系统现状

### 2.1 现有 Hooks 实现

项目中已有 `gitcommit-feishu-notifier.cjs` Hook 实现，提供了参考模式：
- 使用 Node.js CommonJS 格式
- 从 stdin 读取 JSON 输入
- 使用 https 模块进行 HTTP 请求
- 通过 exit code 控制行为

### 2.2 Claude Code Hooks 特性

根据官方文档，相关事件的 input schema：

#### PreCompact Input
```json
{
  "session_id": "abc123",
  "transcript_path": "/Users/.../.claude/projects/.../session.jsonl",
  "cwd": "/Users/...",
  "permission_mode": "default",
  "hook_event_name": "PreCompact",
  "trigger": "manual|auto",
  "custom_instructions": ""
}
```

#### SessionEnd Input
```json
{
  "session_id": "abc123",
  "transcript_path": "/Users/.../.claude/projects/.../session.jsonl",
  "cwd": "/Users/...",
  "permission_mode": "default",
  "hook_event_name": "SessionEnd",
  "reason": "clear|logout|prompt_input_exit|bypass_permissions_disabled|other"
}
```

### 2.3 技术选型

采用纯 **Shell 脚本** 实现，使用 `curl` 调用 LLM API：
- 无额外依赖，仅需 `jq` 和 `curl`
- 轻量级，启动快
- 与现有 hooks 实现风格一致

## 3. 实现方案

### 3.1 架构设计

```
claude/hooks/memory/
├── settings.json           # Hooks 配置（示例，需合并到用户设置）
├── memory-hook.sh          # Hook 主脚本（完整实现）
└── README.md               # 使用说明
```

### 3.2 Memory 文件结构

```
{cwd}/.claude/memory/
├── memory.md               # 主 memory 文件（合并后，限制 1000 行）
├── memory-20240115.md      # 每日 memory 文件
├── memory-20240116.md
└── ...
```

### 3.3 配置结构 (settings.json 示例)

```json
{
  "hooks": {
    "PreCompact": [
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

### 3.4 工作流程

```
┌─────────────────┐
│  PreCompact /   │
│   SessionEnd    │
└────────┬────────┘
         │ stdin (JSON)
         ▼
┌─────────────────────────────────────────────────┐
│              memory-hook.sh                      │
│  ┌─────────────────────────────────────────┐    │
│  │ 1. 解析 input，提取 transcript_path      │    │
│  │ 2. 读取 transcript，提取对话内容         │    │
│  │ 3. 调用 LLM API (curl) 进行总结          │    │
│  │ 4. 写入每日 memory 文件                  │    │
│  │ 5. 合并到主 memory 文件（限制 1000 行）   │    │
│  └─────────────────────────────────────────┘    │
└─────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────┐
│  .claude/memory/                                 │
│  ├── memory-{yyyyMMdd}.md  ← 当日新增内容       │
│  └── memory.md             ← 合并后的主文件      │
└─────────────────────────────────────────────────┘
```

### 3.5 核心实现设计

#### 3.5.1 memory-hook.sh（主脚本）

**主要功能模块**：

```bash
#!/bin/bash
# Memory Hook - 基于 Claude Code Hooks 的 Memory 系统
# 触发事件: PreCompact, SessionEnd

# ============================================================================
# 配置
# ============================================================================
MAX_MEMORY_LINES=1000                    # 主 memory 文件最大行数
MAX_TRANSCRIPT_CHARS=100000              # 发送给 LLM 的最大字符数（10万字）

# ============================================================================
# 函数定义
# ============================================================================

# 1. parse_input()        - 解析 stdin JSON 输入
# 2. read_transcript()    - 读取并解析 transcript JSONL
# 3. call_llm()           - 调用 LLM API 进行总结
# 4. write_daily_memory() - 写入每日 memory 文件
# 5. merge_memory()       - 合并到主 memory 文件
# 6. trim_memory()        - 限制主 memory 文件行数

# ============================================================================
# 主流程
# ============================================================================
main() {
    parse_input
    read_transcript
    call_llm
    write_daily_memory
    merge_memory
}
```

#### 3.5.2 LLM API 调用 (curl)

```bash
call_llm() {
    local api_base="${MEMORY_LLM_API_BASE:-https://api.openai.com/v1}"
    local api_key="${MEMORY_LLM_API_KEY}"
    local model="${MEMORY_LLM_MODEL:-gpt-4o-mini}"

    # 构造请求 JSON
    local request_body=$(jq -n \
        --arg model "$model" \
        --arg content "$PROMPT_WITH_TRANSCRIPT" \
        '{
            model: $model,
            messages: [
                {role: "user", content: $content}
            ],
            response_format: {type: "json_object"}
        }')

    # 调用 API
    local response=$(curl -s -X POST "${api_base}/chat/completions" \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer ${api_key}" \
        -d "$request_body")

    # 解析响应
    echo "$response" | jq -r '.choices[0].message.content'
}
```

#### 3.5.3 LLM Prompt 设计

```
你是一个 AI 助手行为分析专家。请分析以下 Claude Code session 的对话记录，提取：

1. **用户偏好**：
   - 用户使用指令性语言（如"请不要"、"请一定要"、"请确保"、"always"、"never"）表达的偏好
   - 用户对某些做法表示不满或纠正的内容
   - 用户强调的工作方式或代码风格

2. **采纳结果**：
   - Claude 提出的建议/方案被用户接受的内容
   - Claude 编写的代码被用户保留（未修改或撤销）的内容
   - 用户明确表示满意或同意的内容

请以 JSON 格式输出：
{
  "preferences": [
    {
      "category": "code_style|workflow|communication|other",
      "content": "具体偏好描述"
    }
  ],
  "adoptions": [
    {
      "category": "code|design|suggestion|other",
      "content": "被采纳的内容描述"
    }
  ],
  "should_save": true/false
}

如果没有发现有价值的偏好或采纳结果，设置 should_save 为 false。

--- 对话记录开始 ---
{transcript_content}
--- 对话记录结束 ---
```

#### 3.5.4 Memory 文件格式

**每日 Memory 文件** (`.claude/memory/memory-20240115.md`)：

```markdown
# Memory - 2024-01-15

## 用户偏好

### code_style
- 不要在代码中添加不必要的注释

### workflow
- 修改代码前先阅读相关文件

## 项目决策

### design
- 使用 hooks 机制实现 memory 系统
```

**主 Memory 文件** (`.claude/memory/memory.md`)：

```markdown
# Project Memory

> 此文件由 Claude Code Memory Hook 自动生成和更新。
> 记录用户偏好和项目决策，帮助 Claude 更好地理解用户需求。
> 最大行数限制：1000 行（超出时自动移除最旧记录）

## 用户偏好

### code_style
- 不要在代码中添加不必要的注释 (2024-01-15)
- 使用 TypeScript 而非 JavaScript (2024-01-15)

### workflow
- 修改代码前先阅读相关文件 (2024-01-15)

## 项目决策

### design
- 使用 hooks 机制实现 memory 系统 (2024-01-15)

### tech
- LLM 调用使用 curl + OpenAI 兼容 API (2024-01-15)
```

### 3.6 LLM API 配置

使用环境变量配置 LLM API：
- `MEMORY_LLM_API_BASE`: API Base URL（默认 `https://api.openai.com/v1`）
- `MEMORY_LLM_API_KEY`: API Key（必需）
- `MEMORY_LLM_MODEL`: 模型名称（默认 `gpt-4o-mini`）

支持 OpenAI 兼容的 API（如 OpenRouter、Azure OpenAI、本地部署的模型等）。

## 4. 实现关键点

### 4.1 异步执行

所有 hooks 配置 `"async": true`，确保：
- 不阻塞 Claude Code 的正常工作流
- 不影响用户交互体验
- 即使 hook 执行失败也不影响主流程

### 4.2 Transcript 解析

Transcript 文件为 JSONL 格式，每行一个 JSON 对象：
```jsonl
{"type":"user","message":"请帮我修改这个文件"}
{"type":"assistant","message":"好的，我来修改..."}
{"type":"tool_use","tool":"Edit","input":{...}}
{"type":"tool_result","result":{...}}
```

需要正确解析各类消息类型，重点关注：
- `type: "user"` - 用户输入
- `type: "assistant"` - Claude 响应

使用 `jq` 解析 JSONL：
```bash
# 提取用户和助手消息
jq -s '[.[] | select(.type == "user" or .type == "assistant")]' "$TRANSCRIPT_PATH"
```

### 4.3 去重机制

避免相同偏好/决策被重复添加：
1. 每日 memory 文件独立，避免同一天重复
2. 合并时检查主 memory 是否已存在相同内容
3. 使用 `grep` 进行简单的文本匹配去重

### 4.4 主 Memory 行数限制

主 memory 文件限制为 1000 行：
```bash
trim_memory() {
    local memory_file="$1"
    local max_lines=1000
    local current_lines=$(wc -l < "$memory_file")

    if [ "$current_lines" -gt "$max_lines" ]; then
        # 保留文件头部（标题和说明）+ 最新内容
        # 移除中间最旧的记录
        head -n 10 "$memory_file" > "$memory_file.tmp"
        tail -n $((max_lines - 10)) "$memory_file" >> "$memory_file.tmp"
        mv "$memory_file.tmp" "$memory_file"
    fi
}
```

### 4.5 错误处理

- Hook 执行失败时静默退出（exit 0），不影响主流程
- 记录错误日志到 `~/.claude/logs/memory-hook.log`
- API 调用超时或失败时放弃本次更新

### 4.6 隐私考虑

- Transcript 可能包含敏感信息
- 限制发送给 LLM 的字符数（默认 100000 字符）
- 只发送用户和助手消息，不发送工具执行详情

## 5. 测试用例

### 5.1 单元测试

| 测试项 | 输入 | 预期输出 |
|--------|------|----------|
| 解析 PreCompact 事件 | PreCompact JSON | 正确提取 transcript_path, cwd |
| 解析 SessionEnd 事件 | SessionEnd JSON | 正确提取 transcript_path, cwd |
| 解析 transcript JSONL | 示例 JSONL 文件 | 正确解析 user 和 assistant 消息 |
| LLM 响应解析 | 示例 LLM JSON 响应 | 正确提取 preferences 和 adoptions |
| Memory 去重 | 重复偏好 | 不添加重复项 |
| Memory 合并 | 新旧 memory | 正确合并不丢失内容 |
| 行数限制 | 超过 1000 行的 memory | 正确裁剪到 1000 行 |

### 5.2 集成测试

| 测试场景 | 步骤 | 预期结果 |
|----------|------|----------|
| PreCompact 触发 | 1. 在 session 中进行对话表达偏好<br>2. 执行 /compact | 每日 memory 和主 memory 被更新 |
| SessionEnd 触发 | 1. 在 session 中进行对话<br>2. 退出 Claude Code | 每日 memory 和主 memory 被更新 |
| 异步执行不阻塞 | 1. 触发 hook<br>2. 继续 Claude Code 操作 | Claude Code 立即响应，不等待 hook |
| 错误恢复 | 1. 配置错误的 API Key<br>2. 触发 hook | Claude Code 正常工作，日志记录错误 |
| 去重验证 | 1. 多次表达相同偏好<br>2. 多次触发 hook | memory.md 中只有一条记录 |
| 行数限制验证 | 1. 生成大量 memory<br>2. 检查主文件行数 | 主 memory 不超过 1000 行 |

## 6. 风险与缓解

| 风险 | 影响 | 缓解措施 |
|------|------|----------|
| LLM API 调用失败 | 无法更新 memory | 设置重试机制，失败时记录日志 |
| Transcript 文件过大 | LLM 处理超时 | 限制发送的对话长度，只取最近 N 轮 |
| 频繁触发导致 API 成本 | 费用增加 | 使用低成本模型，添加冷却时间 |
| 隐私泄露 | 敏感信息被发送 | 添加敏感信息过滤，支持本地模型 |

## 7. 后续优化

1. **本地模型支持**：支持 Ollama 等本地 LLM，避免隐私问题
2. **智能触发**：只在对话内容足够丰富时才触发总结
3. **Memory 版本控制**：支持查看历史版本和回滚
4. **跨项目同步**：支持将通用偏好同步到全局配置

## 8. 附录

### 8.1 相关文档

- [Claude Code Hooks 官方文档](https://code.claude.com/docs/en/hooks)
- [现有 Hook 实现参考](../claude/hooks/gitcommit-feishu-notifier.cjs)

### 8.2 依赖

- Bash 4.0+
- jq (命令行 JSON 处理)
- curl (HTTP 请求)
