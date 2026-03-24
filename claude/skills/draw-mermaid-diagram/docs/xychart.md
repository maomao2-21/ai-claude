# XY Chart 图表

## 概述

| 属性 | 值 |
|------|-----|
| **关键字** | `xychart-beta` |
| **用途** | 折线图、柱状图、趋势分析、数据对比 |
| **Note 支持** | ❌ 不支持 |
| **颜色支持** | ✅ Theme 变量自定义 |

---

## 基础语法

### 声明方式

```mermaid
xychart-beta
    title "Sales Revenue"
    x-axis [jan, feb, mar, apr, may, jun]
    y-axis "Revenue (in $)" 4000 --> 11000
    bar [5000, 6000, 7500, 8200, 9500, 10500]
    line [5000, 6000, 7500, 8200, 9500, 10500]
```

---

## 基本元素

### 标题 title

```mermaid
xychart-beta
    title "月度销售报告"
    x-axis [A, B, C]
    bar [10, 20, 30]
```

### X轴 x-axis

```mermaid
xychart-beta
    x-axis "月份" [1月, 2月, 3月, 4月, 5月, 6月]
    bar [10, 20, 30, 25, 35, 40]
```

**语法**: `x-axis ["标签1", "标签2", ...]` 或 `x-axis 最小值 --> 最大值`

### Y轴 y-axis

```mermaid
xychart-beta
    x-axis [A, B, C]
    y-axis "数值" 0 --> 100
    bar [30, 60, 80]
```

**语法**: `y-axis "标签" 最小值 --> 最大值`

---

## 图表类型

### 柱状图 bar

```mermaid
xychart-beta
    title "柱状图示例"
    x-axis [Q1, Q2, Q3, Q4]
    y-axis "收入(万)" 0 --> 500
    bar [120, 180, 250, 380]
```

### 折线图 line

```mermaid
xychart-beta
    title "折线图示例"
    x-axis [1月, 2月, 3月, 4月, 5月]
    y-axis "用户数(万)" 0 --> 100
    line [20, 35, 45, 60, 80]
```

### 混合图表

```mermaid
xychart-beta
    title "销售与利润对比"
    x-axis [Q1, Q2, Q3, Q4]
    y-axis 0 --> 500
    bar "销售额" [200, 280, 350, 420]
    line "利润" [50, 80, 120, 180]
```

---

## 方向设置

### 水平方向 (默认)

```mermaid
xychart-beta horizontal
    title "水平图表"
    x-axis [A, B, C, D]
    bar [25, 40, 35, 50]
```

### 垂直方向

```mermaid
xychart-beta vertical
    title "垂直图表"
    x-axis [A, B, C, D]
    bar [25, 40, 35, 50]
```

---

## 样式与颜色 ⭐

### 使用主题变量

```mermaid
%%{init: {"themeVariables": {
    "xyChart": {
        "plotColorPalette": "#ff0000, #00ff00, #0000ff"
    }
}}}%%
xychart-beta
    title "自定义颜色"
    x-axis [A, B, C]
    bar [30, 50, 40]
    line [25, 45, 35]
```

### 设置线条和柱状颜色

```mermaid
%%{init: {"themeVariables": {
    "xyChart": {
        "backgroundColor": "#ffffff",
        "plotColorPalette": "#4CAF50, #2196F3, #FF9800"
    }
}}}%%
xychart-beta
    title "多系列颜色"
    x-axis [1月, 2月, 3月]
    bar "系列A" [30, 40, 35]
    bar "系列B" [25, 35, 45]
    line "趋势" [20, 38, 42]
```

---

## 配置选项

### 图表尺寸

```mermaid
%%{init: {"xyChart": {"width": 800, "height": 500}}}%%
xychart-beta
    title "大尺寸图表"
    x-axis [A, B, C, D, E]
    bar [10, 20, 30, 25, 35]
```

### 配置参数

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `width` | 图表宽度 | 700 |
| `height` | 图表高度 | 500 |
| `titleFontSize` | 标题字号 | 20 |
| `titlePadding` | 标题内边距 | 10 |
| `showTitle` | 显示标题 | true |
| `xAxis.labelFontSize` | X轴标签字号 | 14 |
| `yAxis.labelFontSize` | Y轴标签字号 | 14 |
| `chartOrientation` | 图表方向 | horizontal |

---

## 完整示例

### 月度销售对比

```mermaid
xychart-beta
    title "2024年月度销售数据"
    x-axis "月份" [1月, 2月, 3月, 4月, 5月, 6月, 7月, 8月, 9月, 10月, 11月, 12月]
    y-axis "金额(万元)" 0 --> 500
    bar "销售额" [180, 210, 280, 320, 290, 350, 380, 420, 390, 410, 450, 520]
    line "目标" [200, 220, 250, 300, 280, 330, 360, 400, 370, 400, 430, 500]
```

### 多产品对比

```mermaid
xychart-beta
    title "产品季度销量对比"
    x-axis [Q1, Q2, Q3, Q4]
    y-axis "销量(万件)" 0 --> 200
    bar "产品A" [80, 100, 120, 150]
    bar "产品B" [60, 80, 90, 110]
    bar "产品C" [40, 50, 70, 85]
```

### 趋势分析

```mermaid
xychart-beta
    title "用户增长趋势"
    x-axis [2020, 2021, 2022, 2023, 2024]
    y-axis "用户数(万)" 0 --> 1000
    line "注册用户" [100, 200, 400, 650, 900]
    line "活跃用户" [50, 120, 280, 450, 680]
    line "付费用户" [10, 40, 100, 180, 320]
```

### 数据范围示例

```mermaid
xychart-beta
    title "温度变化"
    x-axis 0 --> 24
    y-axis "温度(°C)" -10 --> 40
    line [5, 3, 2, 1, 2, 5, 10, 18, 25, 30, 32, 33, 35, 34, 32, 28, 24, 20, 16, 12, 10, 8, 7, 6]
```

### 业务仪表板

```mermaid
%%{init: {"xyChart": {"width": 800, "height": 400}}}%%
xychart-beta
    title "电商平台核心指标"
    x-axis [周一, 周二, 周三, 周四, 周五, 周六, 周日]
    y-axis "数值" 0 --> 1000
    bar "订单数" [320, 380, 410, 450, 520, 780, 650]
    line "GMV(万)" [120, 150, 180, 200, 250, 380, 300]
    line "UV(百)" [500, 520, 550, 600, 700, 900, 800]
```

---

## 常见错误

1. **使用 beta 版本关键字**:
   ```text
   ✅ xychart-beta
   ❌ xychart
   ❌ xyChart
   ```

2. **X轴数据用方括号**:
   ```text
   ✅ x-axis [A, B, C]
   ❌ x-axis A, B, C
   ❌ x-axis (A, B, C)
   ```

3. **数据点数量必须匹配X轴标签数量**:
   ```text
   ✅ x-axis [A, B, C]
      bar [10, 20, 30]
   ❌ x-axis [A, B, C]
      bar [10, 20]
   ```

4. **Y轴范围使用箭头**:
   ```text
   ✅ y-axis 0 --> 100
   ❌ y-axis 0 - 100
   ❌ y-axis 0 to 100
   ```

5. **标题使用引号**:
   ```text
   ✅ title "图表标题"
   ⚠️ title 图表标题  # 可能有问题
   ```

6. **系列名称可选**:
   ```text
   ✅ bar [10, 20, 30]
   ✅ bar "系列名" [10, 20, 30]
   ```
