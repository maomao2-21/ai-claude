# Quadrant Chart 象限图

## 概述

| 属性 | 值 |
|------|-----|
| **关键字** | `quadrantChart` |
| **用途** | 优先级矩阵、决策分析、SWOT分析、竞品对比 |
| **Note 支持** | ❌ 不支持 |
| **颜色支持** | ✅ Point styling / Theme 变量 |

---

## 基础语法

### 声明方式

```mermaid
quadrantChart
    title Priority Matrix
    x-axis Low Urgency --> High Urgency
    y-axis Low Importance --> High Importance
    quadrant-1 Do First
    quadrant-2 Schedule
    quadrant-3 Delegate
    quadrant-4 Eliminate
    Task A: [0.8, 0.9]
    Task B: [0.3, 0.7]
    Task C: [0.7, 0.3]
```

---

## 基本元素

### 标题 title

```mermaid
quadrantChart
    title 需求优先级分析
    任务1: [0.5, 0.5]
```

### X轴 x-axis

```mermaid
quadrantChart
    x-axis 低风险 --> 高风险
    任务: [0.5, 0.5]
```

### Y轴 y-axis

```mermaid
quadrantChart
    y-axis 低收益 --> 高收益
    任务: [0.5, 0.5]
```

### 象限标签

```mermaid
quadrantChart
    x-axis 低 --> 高
    y-axis 低 --> 高
    quadrant-1 高优先
    quadrant-2 重点关注
    quadrant-3 低优先
    quadrant-4 可忽略
    点A: [0.7, 0.8]
```

**象限位置**:
- `quadrant-1`: 右上 (高X, 高Y)
- `quadrant-2`: 左上 (低X, 高Y)
- `quadrant-3`: 左下 (低X, 低Y)
- `quadrant-4`: 右下 (高X, 低Y)

---

## 数据点

### 基本语法

```text
点名称: [x坐标, y坐标]
```

坐标范围: 0.0 到 1.0

### 示例

```mermaid
quadrantChart
    title 产品功能评估
    x-axis 用户价值低 --> 用户价值高
    y-axis 开发成本低 --> 开发成本高
    quadrant-1 重点投入
    quadrant-2 谨慎考虑
    quadrant-3 快速实现
    quadrant-4 优先开发
    
    用户登录: [0.9, 0.3]
    支付功能: [0.85, 0.7]
    社交分享: [0.4, 0.2]
    AI推荐: [0.7, 0.9]
    夜间模式: [0.3, 0.1]
    多语言: [0.5, 0.6]
```

---

## 样式与颜色 ⭐

### 点样式

```mermaid
%%{init: {"quadrantChart": {"pointRadius": 10, "pointLabelFontSize": 12}}}%%
quadrantChart
    title 带样式的象限图
    x-axis 低 --> 高
    y-axis 低 --> 高
    A: [0.3, 0.3]
    B: [0.7, 0.7]
```

### 主题变量

```mermaid
%%{init: { 'theme': 'base', 'themeVariables': {
    'quadrant1Fill': '#e8f5e9',
    'quadrant2Fill': '#fff3e0',
    'quadrant3Fill': '#ffebee',
    'quadrant4Fill': '#e3f2fd',
    'quadrant1TextFill': '#2e7d32',
    'quadrant2TextFill': '#ef6c00',
    'quadrant3TextFill': '#c62828',
    'quadrant4TextFill': '#1565c0'
}}}%%
quadrantChart
    title 自定义颜色
    x-axis 低 --> 高
    y-axis 低 --> 高
    quadrant-1 区域1
    quadrant-2 区域2
    quadrant-3 区域3
    quadrant-4 区域4
    点A: [0.8, 0.8]
    点B: [0.2, 0.8]
    点C: [0.2, 0.2]
    点D: [0.8, 0.2]
```

### 颜色变量

| 变量 | 说明 |
|------|------|
| `quadrant1Fill` | 象限1填充色 |
| `quadrant2Fill` | 象限2填充色 |
| `quadrant3Fill` | 象限3填充色 |
| `quadrant4Fill` | 象限4填充色 |
| `quadrant1TextFill` | 象限1文字色 |
| `quadrant2TextFill` | 象限2文字色 |
| `quadrant3TextFill` | 象限3文字色 |
| `quadrant4TextFill` | 象限4文字色 |
| `quadrantPointFill` | 点填充色 |
| `quadrantPointTextFill` | 点标签色 |

---

## 配置选项

```mermaid
%%{init: {"quadrantChart": {
    "chartWidth": 500,
    "chartHeight": 500,
    "titleFontSize": 20,
    "titlePadding": 10,
    "quadrantPadding": 5,
    "xAxisLabelPadding": 30,
    "yAxisLabelPadding": 30,
    "xAxisLabelFontSize": 14,
    "yAxisLabelFontSize": 14,
    "quadrantLabelFontSize": 14,
    "quadrantTextTopPadding": 5,
    "pointTextPadding": 5,
    "pointLabelFontSize": 10,
    "pointRadius": 5
}}}%%
quadrantChart
    title 配置示例
    x-axis 低 --> 高
    y-axis 低 --> 高
    A: [0.5, 0.5]
```

---

## 完整示例

### 艾森豪威尔矩阵

```mermaid
%%{init: { 'theme': 'base', 'themeVariables': {
    'quadrant1Fill': '#c8e6c9',
    'quadrant2Fill': '#fff9c4',
    'quadrant3Fill': '#ffcdd2',
    'quadrant4Fill': '#bbdefb',
    'quadrant1TextFill': '#1b5e20',
    'quadrant2TextFill': '#f57f17',
    'quadrant3TextFill': '#b71c1c',
    'quadrant4TextFill': '#0d47a1'
}}}%%
quadrantChart
    title 艾森豪威尔矩阵 - 任务优先级
    x-axis 不紧急 --> 紧急
    y-axis 不重要 --> 重要
    quadrant-1 DO 立即执行
    quadrant-2 DECIDE 计划执行
    quadrant-3 DELETE 尽量避免
    quadrant-4 DELEGATE 委托他人
    
    项目上线: [0.9, 0.95]
    客户投诉: [0.85, 0.8]
    季度汇报: [0.7, 0.75]
    战略规划: [0.2, 0.9]
    团队培训: [0.3, 0.7]
    技术调研: [0.25, 0.65]
    邮件回复: [0.8, 0.3]
    会议参加: [0.6, 0.25]
    社交应酬: [0.4, 0.15]
    琐碎事务: [0.3, 0.1]
```

### 竞品分析

```mermaid
quadrantChart
    title 竞品功能分析
    x-axis 功能完整度低 --> 功能完整度高
    y-axis 用户体验差 --> 用户体验好
    quadrant-1 市场领导者
    quadrant-2 体验驱动型
    quadrant-3 待改进区
    quadrant-4 功能驱动型
    
    我们产品: [0.75, 0.8]
    竞品A: [0.9, 0.7]
    竞品B: [0.6, 0.85]
    竞品C: [0.8, 0.5]
    竞品D: [0.4, 0.4]
    竞品E: [0.3, 0.6]
```

### 风险评估

```mermaid
%%{init: { 'theme': 'base', 'themeVariables': {
    'quadrant1Fill': '#ffcdd2',
    'quadrant2Fill': '#fff9c4',
    'quadrant3Fill': '#c8e6c9',
    'quadrant4Fill': '#fff9c4'
}}}%%
quadrantChart
    title 项目风险评估矩阵
    x-axis 发生概率低 --> 发生概率高
    y-axis 影响程度低 --> 影响程度高
    quadrant-1 高风险-需立即处理
    quadrant-2 中风险-需预防
    quadrant-3 低风险-可接受
    quadrant-4 中风险-需监控
    
    技术架构风险: [0.3, 0.9]
    人员离职风险: [0.6, 0.7]
    需求变更风险: [0.8, 0.6]
    供应商风险: [0.4, 0.5]
    安全风险: [0.25, 0.85]
    进度延期风险: [0.7, 0.4]
    预算超支风险: [0.5, 0.3]
```

---

## 常见错误

1. **坐标范围**: 必须在 0.0 到 1.0 之间
   ```text
   ✅ 点A: [0.5, 0.8]
   ❌ 点A: [50, 80]
   ❌ 点A: [1.5, 0.8]
   ```

2. **坐标格式**: 使用方括号和逗号
   ```text
   ✅ 点A: [0.5, 0.5]
   ❌ 点A: (0.5, 0.5)
   ❌ 点A: 0.5, 0.5
   ```

3. **象限编号**: quadrant-1 是右上角，逆时针编号
   ```text
   quadrant-1: 右上
   quadrant-2: 左上
   quadrant-3: 左下
   quadrant-4: 右下
   ```

4. **轴标签箭头**: 使用 `-->` 表示方向
   ```text
   ✅ x-axis 低 --> 高
   ❌ x-axis 低 -> 高
   ```

5. **避免点名重复**: 每个点名称应唯一
