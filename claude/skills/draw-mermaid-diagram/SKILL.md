---
name: draw-mermaid-diagram
description: 生成精确的 Mermaid 图表代码，支持21种图表类型（流程图、时序图、类图等）。当用户要求创建图表、绘制图表、可视化流程、展示系统架构或将描述转换为可视化图表时使用。
allowed-tools: [Read]
---

# Mermaid 图表生成器

## 快速开始

此技能帮助根据用户需求生成精确的 Mermaid 图表代码。支持 21 种图表类型，涵盖所有主流可视化需求。

**何时使用此技能：**
- 用户要求创建/绘制/生成图表
- 用户提到流程、架构的可视化
- 用户想将文本描述转换为可视化图表
- 检测到关键词：流程图、时序图、类图、状态图等

## 核心能力

1. **自动图表类型选择** - 分析需求并推荐最合适的图表类型
2. **语法精确性** - 基于官方文档生成正确的 Mermaid 代码
3. **智能样式** - 使用颜色和样式增强可读性
4. **Note 注释** - 在支持的图表中添加注释以突出重点
5. **自动校验** - 生成的代码通过 mermaid-cli 脚本自动校验，确保语法正确

## 执行指南（最重要）

**执行此技能时的工作流程：**

```
┌─────────────────────┐
│ 1. 检查环境依赖     │
│ (check-env.js)      │
└──────────┬──────────┘
           │
┌──────────▼──────────┐
│ 2. 分析用户需求     │
└──────────┬──────────┘
           │
┌──────────▼──────────┐
│ 3. 选择图表类型     │
└──────────┬──────────┘
           │
┌──────────▼──────────────┐
│ 4. 读取对应语法文档    │
│    (docs/*.md)         │
│    - 关键字、语法      │
│    - 常见错误          │
└──────────┬──────────────┘
           │
┌──────────▼──────────┐
│ 5. 生成Mermaid代码  │
└──────────┬──────────┘
           │
┌──────────▼──────────────┐
│ 6. 校验代码语法        │
│    (validate.js)        │
│    最多重试3次          │
└──────────┬──────────────┘
           │
    ┌──────▼──────┐
    │   校验成功? │
    └──┬───────┬──┘
       │       │
      是      否
       │       │
      ▼       │
   返回代码    │
   给用户     │
      ✅      │
              ▼
      ┌──────────────────┐
      │已达最大重试次数? │
      └──┬───────┬───────┘
         │       │
        否       是
         │       │
         │       ▼
         │    返回错误信息
         │    给用户手动修复
         │       ❌
         │
         ▼
      返回错误信息
      给Claude
      └──────┬───────┘
             │
      ┌──────▼────────────┐
      │Claude根据错误     │
      │修改代码           │
      │回到步骤6重新校验   │
      │(重试计数递增)      │
      └──────────────────┘
```

**关键规则：**
- ⭐ **强制**: 在生成代码前必须读取 `docs/*.md` 中的对应语法文档
- ⭐ **强制**: 生成代码后必须通过 `validate.js` 进行校验
- ⭐ **强制**: 校验失败时，Claude 根据错误信息修改代码并重新校验（最多 3 次）
- ⭐ **强制**: 超过 3 次仍未通过，返回错误信息给用户手动修复
- 准确率 > 速度 - 宁可花时间读文档，也不要生成有错误的代码

**所需脚本：**
- `scripts/check-env.js` - 检查 mermaid-cli 等依赖是否已安装
- `scripts/validate.js` - 校验 Mermaid 代码语法（仅校验，不修复）
- 详见 `scripts/README.md`

**最大重试次数：3 次**

防止无限循环。如果反复修复后仍未通过校验，将错误信息和代码返回给用户进行手动审查。

## 支持的图表类型

### 最常用 (P0)

| 图表 | 关键字 | 适用场景 | 参考文档 |
|------|--------|---------|---------|
| 流程图 | `flowchart` | 流程、决策、工作流 | [flowchart.md](docs/flowchart.md) |
| 时序图 | `sequenceDiagram` | API调用、消息传递 | [sequence.md](docs/sequence.md) |
| 类图 | `classDiagram` | OOP设计、类关系 | [class.md](docs/class.md) |
| 状态图 | `stateDiagram-v2` | 状态机、生命周期 | [state.md](docs/state.md) |
| 甘特图 | `gantt` | 项目计划、时间线 | [gantt.md](docs/gantt.md) |

### 常用 (P1)

| 图表 | 关键字 | 适用场景 | 参考文档 |
|------|--------|---------|---------|
| ER图 | `erDiagram` | 数据库设计 | [er.md](docs/er.md) |
| 用户旅程 | `journey` | 用户体验、满意度 | [user-journey.md](docs/user-journey.md) |
| 饼图 | `pie` | 数据占比 | [pie.md](docs/pie.md) |
| Git图 | `gitGraph` | 分支策略 | [gitgraph.md](docs/gitgraph.md) |
| 思维导图 | `mindmap` | 知识结构、头脑风暴 | [mindmap.md](docs/mindmap.md) |
| 时间轴 | `timeline` | 历史事件、里程碑 | [timeline.md](docs/timeline.md) |

### 专业场景 (P2)

| 图表 | 关键字 | 适用场景 | 参考文档 |
|------|--------|---------|---------|
| 象限图 | `quadrantChart` | 优先级矩阵 | [quadrant.md](docs/quadrant.md) |
| 需求图 | `requirementDiagram` | 需求追溯 | [requirement.md](docs/requirement.md) |
| C4图 | `C4Context`, `C4Container` 等 | 系统架构 | [c4.md](docs/c4.md) |
| ZenUML | `zenuml` | 时序图替代语法 | [zenuml.md](docs/zenuml.md) |
| 桑基图 | `sankey-beta` | 流向可视化、资源分配 | [sankey.md](docs/sankey.md) |
| XY图表 | `xychart-beta` | 折线图、柱状图 | [xychart.md](docs/xychart.md) |
| 块图 | `block-beta` | 系统组件、布局 | [block.md](docs/block.md) |

### 新兴/小众 (P3)

| 图表 | 关键字 | 适用场景 | 参考文档 |
|------|--------|---------|---------|
| 数据包图 | `packet-beta` | 网络协议、报文格式 | [packet.md](docs/packet.md) |
| 看板 | `kanban` | 任务管理 | [kanban.md](docs/kanban.md) |
| 架构图 | `architecture-beta` | 云架构、基础设施 | [architecture.md](docs/architecture.md) |

**快速选择指南：** 查看 [docs/index.md](docs/index.md) 了解详细的场景选型建议。

## 工作流程

### 步骤 1: 理解需求

分析用户需求，确定：
- 内容类型（流程、交互、数据、时间线等）
- 复杂度（简单还是多层级）
- 是否需要颜色区分
- 是否需要注释标注

### 步骤 2: 选择图表类型

根据场景选择最合适的图表。常见映射：

| 用户需求 | 推荐图表 |
|---------|---------|
| 展示流程/工作流 | `flowchart` |
| 展示系统交互 | `sequenceDiagram` |
| 展示类/对象关系 | `classDiagram` |
| 展示状态转换 | `stateDiagram-v2` |
| 展示项目计划 | `gantt` |
| 展示数据库结构 | `erDiagram` |
| 展示数据占比 | `pie` |
| 展示时间线/里程碑 | `timeline` |
| 展示 Git 分支 | `gitGraph` |
| 展示知识地图 | `mindmap` |

### 步骤 3: 查阅语法文档 ⭐ 强制步骤

**这是最重要的一步，直接决定代码质量。**

在生成代码前，必须读取对应的语法文档：
- `docs/flowchart.md` - 流程图语法
- `docs/sequence.md` - 时序图语法
- `docs/class.md` - 类图语法
- 其他类型参考 `docs/[类型].md`

**重点理解以下内容：**
- 正确的关键字和声明方式
- 所有可用的节点/元素类型
- 箭头/连接线的所有变体
- 样式和颜色的应用方式
- Note/注释的支持情况
- **常见错误部分**（最重要！）

### 步骤 4: 生成代码

严格按照文档中的语法规则生成代码，确保每一行都正确无误。遵循语法文档并应用下面的样式规则。

### 步骤 5: 代码校验 ⭐ 强制步骤

**重要说明：此步骤仅负责校验，不负责修复。修复由 Claude 大模型进行。最多重试 3 次。**

执行校验脚本：
```bash
node scripts/validate.js "你的Mermaid代码"
```

脚本会：
- ✅ 通过 mermaid-cli 进行语法校验
- 📋 返回校验结果（JSON 格式）

**返回值示例：**

校验通过：
```json
{
  "valid": true,
  "error": null
}
```

校验失败：
```json
{
  "valid": false,
  "error": "Error: Parse error on line 3:"
}
```

**处理结果：**
- ✅ 如果 `valid: true` → 返回代码给用户
- ❌ 如果 `valid: false` → Claude 根据错误信息修改代码，重新校验
  - 重试不超过 3 次
  - 超过 3 次仍未通过 → 返回最后的错误，提示用户手动修复

## 代码生成规则

### 规则 1: 语法正确性（最高优先级）

- **严格遵循官方语法** - 每种图表有不同的语法要求
- **使用正确的关键字** - 例如：`stateDiagram-v2` 而非 `stateDiagram`
- **标记 beta 版本** - 例如：`sankey-beta`、`block-beta`、`architecture-beta`

### 规则 2: 颜色使用

**时序图 - rect 背景高亮：**

```mermaid
sequenceDiagram
    rect rgb(200, 220, 255)
        Note over A,B: Phase 1
        A->>B: Message 1
    end
    rect rgb(255, 220, 200)
        Note over B,C: Phase 2
        B->>C: Message 2
    end
```

**流程图/状态图 - classDef：**

```mermaid
flowchart LR
    A[开始]:::start --> B[处理] --> C[结束]:::end
    classDef start fill:#e8f5e9,stroke:#2e7d32
    classDef end fill:#ffebee,stroke:#c62828
```

**颜色建议：**
- 成功/完成：绿色系 `#e8f5e9`, `#c8e6c9`
- 警告/进行中：黄色/橙色系 `#fff3e0`, `#ffe0b2`
- 错误/关键：红色系 `#ffebee`, `#ffcdd2`
- 中性/信息：蓝色系 `#e3f2fd`, `#bbdefb`

### 规则 3: Note 使用

**仅在支持的图表中使用：**

| 图表 | Note 语法 |
|------|-----------|
| 时序图 | `Note right of A: 内容` |
| 状态图 | `note right of State: 内容` |
| 类图 | `note for ClassName "内容"` |
| ZenUML | `// 注释` |

**何时使用 Note：**
- 突出重要步骤
- 解释复杂逻辑
- 添加补充信息

### 规则 4: 复杂图表拆分

**时序图 - 使用多个 rect 区域：**

```mermaid
sequenceDiagram
    rect rgb(200, 220, 255)
        Note over A,B: 阶段 1: 认证
        A->>B: 登录请求
        B-->>A: Token
    end
    rect rgb(220, 255, 220)
        Note over B,C: 阶段 2: 业务逻辑
        B->>C: 业务请求
        C-->>B: 结果
    end
```

**流程图 - 使用 subgraph：**

```mermaid
flowchart TB
    subgraph 阶段1
        A --> B
    end
    subgraph 阶段2
        C --> D
    end
    B --> C
```

## 常见错误检查清单

生成代码后，请验证：

- [ ] 关键字正确（例如：`classDiagram` 而非 `ClassDiagram`）
- [ ] 箭头语法正确（例如：`-->` vs `->` vs `->>`）
- [ ] 引号正确配对
- [ ] 缩进一致（mindmap 特别重要）
- [ ] ID 不包含空格或特殊字符
- [ ] Note 语法仅用于支持的图表
- [ ] rect 块有匹配的 `end`
- [ ] 颜色格式正确（例如：`rgb(r,g,b)` 或 `#hex`）

## 完整示例：用户登录流程

**需求：** 绘制用户登录的时序图，使用颜色标注阶段，为重要步骤添加注释

**分析：**
- 场景：系统交互 → 选择 `sequenceDiagram`
- 需要分阶段 → 使用 `rect rgb()` 区域
- 重要步骤 → 使用 `Note` 注释

**生成代码：**

```mermaid
sequenceDiagram
    autonumber
    participant U as 用户
    participant F as 前端
    participant A as 认证服务
    participant D as 数据库

    rect rgb(230, 240, 255)
        Note over U,F: 输入阶段
        U->>F: 输入凭证
        F->>F: 验证表单
    end

    rect rgb(255, 245, 230)
        Note over F,A: 认证阶段
        F->>+A: 登录请求
        A->>+D: 查询用户
        D-->>-A: 用户信息
        Note right of A: 关键：密码验证
        alt 密码正确
            A->>A: 生成 token
            A-->>-F: 返回 token
        else 密码错误
            A-->>F: 401 未授权
        end
    end

    rect rgb(230, 255, 230)
        Note over U,F: 完成阶段
        F->>F: 存储 token
        F-->>U: 跳转到首页
    end
```

## 验证

所有生成的代码都应在以下环境中验证：

1. [Mermaid Live Editor](https://mermaid.live/) - 官方在线编辑器
2. 支持 Mermaid 的 Markdown 预览器（如 VS Code、Typora）
3. GitHub/GitLab Markdown 渲染

## 参考文档

- **快速选择：** [docs/index.md](docs/index.md) - 基于场景的图表选择指南
- **详细语法：** 查看 `docs/` 目录中的各图表文档
- **官方文档：** [Mermaid 文档](https://mermaid.js.org/)

## 最佳实践建议

1. **先阅读文档** - 每种图表类型都有独特的语法规则（强制）
   - 在生成任何代码前，必须读取对应的 `docs/*.md` 文件
   - 特别关注"常见错误"部分，可以规避大多数问题

2. **使用脚本校验** - 生成代码后必须通过脚本验证（强制，最多 3 次重试）
   ```bash
   node scripts/validate.js "你的代码"
   ```
   - 脚本通过 mermaid-cli 进行语法校验
   - 返回 JSON 格式的校验结果
   - 如果失败，Claude 根据错误信息进行修复
   - 超过 3 次重试仍失败，返回错误给用户手动修复

3. **理解保留字** - 避免使用 Mermaid 保留字作为标识符
   - `end`, `start`, `class`, `function`, `loop` 等
   - 如果不小心使用了，根据校验错误信息进行修复
   - 参考 `scripts/README.md` 的常见错误部分

4. **从简单开始** - 逐步构建复杂图表
   - 先确保简单图表通过校验
   - 再逐步增加复杂性

5. **策略性使用颜色** - 增强可读性但不要过度
   - 参考"代码生成规则"中的颜色建议

6. **保持可读性** - 清晰优于复杂
   - 使用 `subgraph` 或 `rect` 区域组织复杂图表
   - 添加适当的 Note 说明关键步骤
