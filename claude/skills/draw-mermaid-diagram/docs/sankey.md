# Sankey Diagram 桑基图

## 概述

| 属性 | 值 |
|------|-----|
| **关键字** | `sankey-beta` |
| **用途** | 能量流向、资源分配、转化漏斗、数据流 |
| **Note 支持** | ❌ 不支持 |
| **颜色支持** | ✅ Link 颜色配置 |
| **版本要求** | v10.3.0+ |

---

## 基础语法

### 声明方式

```mermaid
sankey-beta

来源1,目标1,100
来源2,目标1,50
来源1,目标2,80
```

**语法**: `源节点,目标节点,流量值`

---

## 数据格式

### CSV 格式

```mermaid
sankey-beta

Electricity,Industrial,300
Electricity,Residential,200
Electricity,Commercial,150
Natural Gas,Industrial,100
Natural Gas,Residential,80
```

### 带双引号

```mermaid
sankey-beta

"太阳能","电网",50
"风能","电网",40
"火电","电网",200
"电网","工业用电",150
"电网","居民用电",100
"电网","商业用电",40
```

> 节点名包含特殊字符时使用双引号

### 空行分隔 (可选)

```mermaid
sankey-beta

SourceA,Middle,100
SourceB,Middle,80

Middle,TargetX,120
Middle,TargetY,60
```

---

## 配置选项

### 链接颜色

```mermaid
%%{init: {"sankey": {"linkColor": "source"}}}%%
sankey-beta

A,X,50
B,X,30
A,Y,40
B,Y,20
```

**linkColor 选项**:

| 值 | 说明 |
|------|------|
| `source` | 使用源节点颜色 |
| `target` | 使用目标节点颜色 |
| `gradient` | 渐变色 (从源到目标) |
| 颜色值 | 固定颜色如 `#ff0000` |

### 节点对齐

```mermaid
%%{init: {"sankey": {"nodeAlignment": "left"}}}%%
sankey-beta

A,B,100
B,C,80
C,D,60
```

**nodeAlignment 选项**:

| 值 | 说明 |
|------|------|
| `left` | 左对齐 |
| `right` | 右对齐 |
| `center` | 居中 |
| `justify` | 两端对齐 (默认) |

---

## 完整示例

### 能源流向图

```mermaid
%%{init: {"sankey": {"linkColor": "gradient"}}}%%
sankey-beta

Coal,Power Plant,450
Natural Gas,Power Plant,200
Natural Gas,Direct Use,150
Oil,Refinery,300
Hydro,Power Plant,100
Solar,Power Plant,80
Wind,Power Plant,60
Nuclear,Power Plant,120

Power Plant,Grid,950
Grid,Losses,50

Grid,Industrial,400
Grid,Residential,250
Grid,Commercial,160

Refinery,Transport,200
Refinery,Chemical,80
Refinery,Other,20

Direct Use,Industrial Heat,100
Direct Use,Residential Heat,50
```

### 网站转化漏斗

```mermaid
%%{init: {"sankey": {"linkColor": "source"}}}%%
sankey-beta

"访问首页","浏览商品",8000
"访问首页","直接离开",2000

"浏览商品","加入购物车",2500
"浏览商品","继续浏览",4000
"浏览商品","离开",1500

"继续浏览","加入购物车",1500
"继续浏览","离开",2500

"加入购物车","开始结算",2800
"加入购物车","放弃购物车",1200

"开始结算","支付成功",2200
"开始结算","支付失败",400
"开始结算","放弃支付",200
```

### 预算分配

```mermaid
sankey-beta

%% 收入来源
"产品销售","总收入",6000
"服务收入","总收入",3000
"其他收入","总收入",1000

%% 成本分配
"总收入","人力成本",3500
"总收入","运营成本",2000
"总收入","营销费用",1500
"总收入","研发投入",1800
"总收入","净利润",1200

%% 人力细分
"人力成本","研发团队",1500
"人力成本","销售团队",1000
"人力成本","运营团队",600
"人力成本","管理层",400

%% 运营细分
"运营成本","办公租金",800
"运营成本","IT基础设施",600
"运营成本","日常开支",600
```

### 数据处理流程

```mermaid
%%{init: {"sankey": {"linkColor": "gradient", "nodeAlignment": "justify"}}}%%
sankey-beta

"原始数据","数据清洗",1000
"API数据","数据清洗",500
"文件导入","数据清洗",300

"数据清洗","有效数据",1500
"数据清洗","无效数据",300

"有效数据","数据转换",1500

"数据转换","结构化数据",1200
"数据转换","转换失败",300

"结构化数据","数据存储",1200

"数据存储","主数据库",800
"数据存储","数据仓库",300
"数据存储","数据湖",100
```

---

## 常见错误

1. **使用 beta 版本关键字**:
   ```text
   ✅ sankey-beta
   ❌ sankey
   ```

2. **CSV 格式**: 三个字段用逗号分隔
   ```text
   ✅ 源,目标,值
   ❌ 源 -> 目标: 值
   ❌ 源-目标-值
   ```

3. **值必须为正数**:
   ```text
   ✅ A,B,100
   ❌ A,B,-100
   ❌ A,B,0
   ```

4. **包含逗号的节点名需要引号**:
   ```text
   ✅ "Node, A",B,100
   ❌ Node, A,B,100
   ```

5. **节点名区分大小写**:
   ```text
   "Source" 和 "source" 是不同的节点
   ```

6. **多层流向**: 中间节点既作为目标又作为源
   ```text
   A,B,100  %% A流向B
   B,C,80   %% B再流向C (B是中间节点)
   ```
