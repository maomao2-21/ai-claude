# Memory Search Skill 开发任务

## 任务列表

| ID | 任务 | 优先级 | 依赖 | 文件 |
|----|------|--------|------|------|
| T1 | 创建 SKILL.md 定义文件 | P0 | - | `claude/skills/memory-search/SKILL.md` |
| T2 | 实现 run.sh 搜索脚本 | P0 | - | `claude/skills/memory-search/run.sh` |
| T3 | 集成测试验证 | P1 | T1, T2 | - |

## 任务分组（正交性分析）

### 分组 A：Skill 文件创建（可并行）

T1 和 T2 修改的是同一目录下的不同文件，可以并行执行。

## 详细任务描述

### T1: 创建 SKILL.md

**文件**: `claude/skills/memory-search/SKILL.md`

**内容要点**:
- name: memory-search
- description: 搜索项目 memory 和 git 历史
- allowed-tools: [Bash]
- 详细使用说明和示例

### T2: 实现 run.sh

**文件**: `claude/skills/memory-search/run.sh`

**功能实现**:
1. 解析参数（keywords, --memory-only, --git-only, --limit）
2. 搜索 `.claude/memory/*.md` 文件
3. 搜索 `git log --grep`
4. 合并结果输出 Markdown

**伪代码**:
```bash
#!/bin/bash

# 解析参数
keywords="$1"
memory_only=false
git_only=false
limit=50

# 搜索 memory 文件
search_memory() {
    if [ -d ".claude/memory" ]; then
        grep -rni "$keyword" .claude/memory/*.md
    fi
}

# 搜索 git log
search_git() {
    git log --grep="$keyword" -n $limit --oneline --all
}

# 合并输出
output_results() {
    echo "## Memory 搜索结果"
    # ...
    echo "## Git 历史匹配"
    # ...
}
```

### T3: 集成测试

**测试步骤**:
1. 确保当前 repo 有 `.claude/memory/` 目录
2. 执行基本搜索测试
3. 验证多关键词搜索
4. 验证参数选项

## 验收标准

- [ ] `SKILL.md` 格式正确，能被 Claude Code 识别
- [ ] `run.sh` 可执行，支持所有参数
- [ ] 搜索结果输出清晰的 Markdown 格式
- [ ] 无匹配时有友好提示
- [ ] Memory 目录不存在时优雅降级
