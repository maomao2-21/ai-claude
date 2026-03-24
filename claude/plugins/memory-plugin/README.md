# Memory Plugin

Claude Code 项目记忆系统插件，自动记录用户偏好、技术决策和功能变更，并支持搜索回顾。

## 功能

### 1. 自动记忆（Memory Hooks）

在 `PreCompact` 和 `SessionEnd` 事件时自动触发：
- 调用 LLM 分析对话记录
- 提取用户偏好 `[偏好]`、技术决策 `[决策]`、功能变更 `[变更]`
- 保存到项目的 `.claude/memory/` 目录

### 2. 记忆搜索（Memory Search Skill）

搜索项目 memory 和 git 历史：

```bash
/memory:memory-search "关键词"
```

## 安装

### 方式 1：通过 Plugin Marketplace（推荐）

```bash
claude plugin install memory@your-marketplace
```

### 方式 2：本地开发测试

```bash
claude --plugin-dir ./claude/plugins/memory-plugin
```

## 依赖

- `bash` 4.0+
- `jq` - JSON 处理工具
- `curl` - HTTP 请求工具

```bash
# macOS
brew install jq

# Ubuntu/Debian
sudo apt-get install jq
```

## Memory 文件结构

安装后，项目中会生成：

```
.claude/memory/
├── memory.md              # 主 Memory（汇总，≤1000行）
└── memory-20250204.md     # 每日详细记录
```

### 条目格式

```markdown
- [偏好] 禁止添加冗余注释 (2025-02-04)
- [决策] 使用 hooks 实现 memory 系统 (2025-02-04)
- [变更] 新增 LLM 智能清理功能 (2025-02-04)
```

## 环境变量

| 变量 | 必需 | 说明 |
|------|------|------|
| `XM_LLM_API_KEY` | 否 | LLM API Key（有内置默认值） |
| `XM_LLM_API_BASE` | 否 | API Base URL |
| `XM_LLM_MODEL` | 否 | 模型名称（默认 kimi-k2.5） |
| `MEMORY_HOOK_DEBUG` | 否 | 设为 1 开启调试日志 |

## 日志

```bash
tail -f ~/.claude/logs/memory-hook.log
```

## 目录结构

```
memory-plugin/
├── .claude-plugin/
│   └── plugin.json          # Plugin 元数据
├── skills/
│   └── memory-search/
│       └── SKILL.md         # 搜索 Skill 定义
├── hooks/
│   └── hooks.json           # Hook 配置
├── scripts/
│   ├── memory-hook.sh       # Memory 提取脚本
│   └── memory-search.sh     # 搜索脚本
└── README.md
```

## License

MIT
