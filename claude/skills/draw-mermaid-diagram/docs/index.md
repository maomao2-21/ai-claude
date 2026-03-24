# Mermaid 图表类型索引

> 这是 Mermaid 所有图表类型的快速参考指南，帮助你根据具体需求选择最合适的图表类型。

**使用场景：**
- 不确定该用哪种图表时，查阅"按场景选择图表"部分
- 需要了解某个图表是否支持 Note 或颜色功能
- 快速查找特定图表的详细文档链接

---

## 图表类型速查表

| 图表 | 关键字 | 用途 | Note | 颜色 | 文档 |
|------|--------|------|------|------|------|
| **流程图** | `flowchart` | 流程、决策、工作流 | ❌ | ✅ classDef/style | [flowchart.md](flowchart.md) |
| **时序图** | `sequenceDiagram` | API调用、消息传递 | ✅ | ✅ rect rgb() | [sequence.md](sequence.md) |
| **类图** | `classDiagram` | OOP设计、类关系 | ✅ | ✅ style | [class.md](class.md) |
| **状态图** | `stateDiagram-v2` | 状态机、生命周期 | ✅ | ✅ classDef | [state.md](state.md) |
| **甘特图** | `gantt` | 项目计划、时间线 | ❌ | ✅ 标签 | [gantt.md](gantt.md) |
| **ER图** | `erDiagram` | 数据库设计 | ❌ | ✅ style | [er.md](er.md) |
| **用户旅程** | `journey` | 用户体验、满意度 | ❌ | ⚠️ 自动 | [user-journey.md](user-journey.md) |
| **饼图** | `pie` | 数据占比 | ❌ | ⚠️ 主题 | [pie.md](pie.md) |
| **Git图** | `gitGraph` | 分支策略 | ❌ | ✅ Theme变量 | [gitgraph.md](gitgraph.md) |
| **思维导图** | `mindmap` | 知识结构、头脑风暴 | ❌ | ✅ class | [mindmap.md](mindmap.md) |
| **时间轴** | `timeline` | 历史事件、里程碑 | ❌ | ✅ Section | [timeline.md](timeline.md) |
| **象限图** | `quadrantChart` | 优先级矩阵 | ❌ | ✅ Theme变量 | [quadrant.md](quadrant.md) |
| **需求图** | `requirementDiagram` | 需求追溯 | ❌ | ✅ style | [requirement.md](requirement.md) |
| **C4图** | `C4Context` 等 | 系统架构 | ❌ | ✅ 内置 | [c4.md](c4.md) |
| **ZenUML** | `zenuml` | 时序图替代语法 | ✅ // | ⚠️ 有限 | [zenuml.md](zenuml.md) |
| **桑基图** | `sankey-beta` | 能量流向、资源分配 | ❌ | ✅ Link颜色 | [sankey.md](sankey.md) |
| **XY图表** | `xychart-beta` | 折线图、柱状图 | ❌ | ✅ Theme变量 | [xychart.md](xychart.md) |
| **块图** | `block-beta` | 系统组件、布局 | ❌ | ✅ style | [block.md](block.md) |
| **数据包图** | `packet-beta` | 网络协议、报文格式 | ❌ | ⚠️ 有限 | [packet.md](packet.md) |
| **看板** | `kanban` | 任务管理 | ❌ | ✅ 元数据 | [kanban.md](kanban.md) |
| **架构图** | `architecture-beta` | 云架构、基础设施 | ❌ | ✅ 图标 | [architecture.md](architecture.md) |

---

## 按场景选择图表

### 📊 流程与决策

| 场景 | 推荐图表 | 原因 |
|------|---------|------|
| 业务流程 | Flowchart | 支持决策分支、子流程 |
| 审批流程 | Flowchart | 清晰的条件判断 |
| 算法流程 | Flowchart | 支持各种形状表示 |
| 状态流转 | State Diagram | 专门表示状态转换 |
| 订单状态 | State Diagram | 支持复合状态、Note |

### 📡 系统交互

| 场景 | 推荐图表 | 原因 |
|------|---------|------|
| API调用 | Sequence Diagram | 支持消息、激活态、颜色分区 |
| 微服务通信 | Sequence Diagram | 清晰的调用顺序 |
| 用户交互 | Sequence Diagram | 支持 Note 说明 |
| 系统架构 | C4 Diagram | 分层视图(Context/Container/Component) |
| 云架构 | Architecture | 支持分组和图标 |

### 🗃️ 数据与结构

| 场景 | 推荐图表 | 原因 |
|------|---------|------|
| 数据库设计 | ER Diagram | 标准ER关系符号 |
| 类设计 | Class Diagram | 支持继承、关联、Note |
| 对象关系 | Class Diagram | UML标准表示 |
| 网络协议 | Packet Diagram | 位字段精确表示 |

### 📅 时间与计划

| 场景 | 推荐图表 | 原因 |
|------|---------|------|
| 项目计划 | Gantt | 任务依赖、时间线 |
| 版本发布 | Timeline | 按时间段分组 |
| 里程碑 | Timeline / Gantt | 关键节点标记 |
| 发展历程 | Timeline | Section 分阶段 |
| Git分支 | GitGraph | 专业分支可视化 |

### 📈 数据展示

| 场景 | 推荐图表 | 原因 |
|------|---------|------|
| 占比分布 | Pie Chart | 简单直观 |
| 趋势分析 | XY Chart | 折线图 |
| 数据对比 | XY Chart | 柱状图 |
| 流量转化 | Sankey | 流向可视化 |
| 优先级矩阵 | Quadrant Chart | 四象限分析 |

### 💡 思维与规划

| 场景 | 推荐图表 | 原因 |
|------|---------|------|
| 头脑风暴 | Mindmap | 层级结构 |
| 知识梳理 | Mindmap | 多种节点形状 |
| 用户体验 | User Journey | 满意度评分 |
| 任务管理 | Kanban | 列+任务+元数据 |
| 需求追溯 | Requirement Diagram | 需求-元素关系 |

---

## Note 语法支持

仅以下图表支持 Note 注释功能：

| 图表 | Note 语法 |
|------|-----------|
| **Sequence Diagram** | `Note right of A:`, `Note left of A:`, `Note over A,B:` |
| **State Diagram** | `note right of State:`, `note left of State:` |
| **Class Diagram** | `note for ClassName "内容"`, `note "通用内容"` |
| **ZenUML** | `// 单行注释` |

---

## 颜色/样式支持

### 完整支持 (classDef / style)

- Flowchart: `classDef`, `style`, `linkStyle`
- Class Diagram: `style`
- State Diagram: `classDef`
- ER Diagram: `style`
- Block Diagram: `classDef`, `style`
- Requirement Diagram: `classDef`, `style`

### RGB 背景高亮

- Sequence Diagram: `rect rgb(r,g,b)` / `rect rgba(r,g,b,a)`

### 主题变量

- GitGraph: `themeVariables.git0-7`
- XY Chart: `themeVariables.xyChart`
- Quadrant Chart: `themeVariables.quadrant1-4Fill`
- Timeline: `themeVariables.cScale0-n`

### 标签/标记

- Gantt: `done`, `active`, `crit`, `milestone`
- User Journey: 自动根据分数(1-5)着色
- Kanban: `@{ priority: high/medium/low }`

---

## 版本要求

以下图表需要较新版本的 Mermaid：

| 图表 | 最低版本 |
|------|---------|
| Sankey | v10.3.0 |
| Packet | v11.0.0 |
| Architecture | v11.1.0 |
| Packet bits 语法 | v11.7.0 |

> 使用 beta 后缀的图表（如 `sankey-beta`）表示功能仍在开发中，语法可能变化。
