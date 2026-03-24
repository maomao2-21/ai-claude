# Block Diagram 块图

## 概述

| 属性 | 值 |
|------|-----|
| **关键字** | `block-beta` |
| **用途** | 系统组件、架构布局、模块关系 |
| **Note 支持** | ❌ 不支持 |
| **颜色支持** | ✅ `style` + `classDef` |

---

## 基础语法

### 声明方式

```mermaid
block-beta
    columns 3
    
    A B C
    D E F
```

---

## 列设置

### columns 定义列数

```mermaid
block-beta
    columns 4
    
    A B C D
    E F G H
```

### 默认单列

```mermaid
block-beta
    A
    B
    C
```

---

## 块定义

### 基本块

```mermaid
block-beta
    columns 3
    
    block1["块1"]
    block2["块2"]
    block3["块3"]
```

### 块形状

```mermaid
block-beta
    columns 4
    
    A["矩形"]
    B("圆角")
    C(("圆形"))
    D{{"六边形"}}
```

### 形状速查表

| 语法 | 形状 |
|------|------|
| `id["文本"]` | 矩形 |
| `id("文本")` | 圆角矩形 |
| `id(("文本"))` | 圆形 |
| `id{{"文本"}}` | 六边形 |
| `id>"文本"]` | 旗帜形 |
| `id<["文本"]>` | 箭头块 |

---

## 块宽度

### 指定跨列宽度

```mermaid
block-beta
    columns 3
    
    A:3
    B:2 C
    D E F
```

**语法**: `块ID:跨列数`

### 示例

```mermaid
block-beta
    columns 4
    
    header["页面头部"]:4
    sidebar["侧边栏"] content["主内容"]:2 ads["广告"]
    footer["页面底部"]:4
```

---

## 空白块

### space 占位

```mermaid
block-beta
    columns 3
    
    A space B
    space C space
```

### 多空格

```mermaid
block-beta
    columns 4
    
    A space:2 B
```

---

## 复合块

### 嵌套块

```mermaid
block-beta
    columns 3
    
    block:outer
        columns 2
        innerA innerB
    end
    B C
```

### 命名嵌套块

```mermaid
block-beta
    columns 2
    
    block:group1["分组1"]
        A B
    end
    
    block:group2["分组2"]
        C D
    end
```

---

## 连接/边

### 基本连接

```mermaid
block-beta
    columns 3
    
    A --> B --> C
    D --> E
```

### 连接类型

```mermaid
block-beta
    columns 2
    
    A["A"] --> B["B"]
    C["C"] --- D["D"]
    E["E"] -.-> F["F"]
    G["G"] ==> H["H"]
```

| 语法 | 说明 |
|------|------|
| `-->` | 箭头 |
| `---` | 无箭头 |
| `-.->` | 虚线箭头 |
| `==>` | 粗箭头 |

### 带文本的连接

```mermaid
block-beta
    columns 2
    
    A["服务A"] -- "调用" --> B["服务B"]
```

---

## 块箭头

### 箭头块

```mermaid
block-beta
    columns 3
    
    A<["左箭头"]>(left)
    B<["下箭头"]>(down)
    C<["右箭头"]>(right)
```

### 方向选项

| 语法 | 方向 |
|------|------|
| `(up)` | 向上 |
| `(down)` | 向下 |
| `(left)` | 向左 |
| `(right)` | 向右 |

---

## 样式与颜色 ⭐

### style 直接样式

```mermaid
block-beta
    columns 3
    
    A["服务A"] B["服务B"] C["服务C"]
    
    style A fill:#e3f2fd,stroke:#1565c0
    style B fill:#fff3e0,stroke:#ef6c00
    style C fill:#e8f5e9,stroke:#2e7d32
```

### classDef 类定义

```mermaid
block-beta
    columns 3
    
    A["核心"]:::core
    B["模块1"]:::module
    C["模块2"]:::module
    
    classDef core fill:#ffebee,stroke:#c62828,stroke-width:2px
    classDef module fill:#e3f2fd,stroke:#1565c0
```

---

## 完整示例

### 系统架构

```mermaid
block-beta
    columns 5
    
    space:2 user(("用户")):1 space:2
    
    space:5
    
    block:frontend["前端层"]:5
        columns 3
        web["Web应用"] app["移动App"] mini["小程序"]
    end
    
    space:5
    
    block:gateway["网关层"]:5
        columns 1
        gw["API网关"]
    end
    
    space:5
    
    block:backend["服务层"]:5
        columns 4
        user_svc["用户服务"]
        order_svc["订单服务"]
        product_svc["商品服务"]
        pay_svc["支付服务"]
    end
    
    space:5
    
    block:data["数据层"]:5
        columns 3
        mysql[("MySQL")]
        redis[("Redis")]
        es[("ES")]
    end
    
    user --> web
    user --> app
    user --> mini
    
    web --> gw
    app --> gw
    mini --> gw
    
    gw --> user_svc
    gw --> order_svc
    gw --> product_svc
    gw --> pay_svc
    
    style user fill:#fff9c4
    style gw fill:#e1f5fe
    
    classDef service fill:#e8f5e9,stroke:#2e7d32
    classDef db fill:#fce4ec,stroke:#c2185b
    
    class user_svc,order_svc,product_svc,pay_svc service
    class mysql,redis,es db
```

### 网页布局

```mermaid
block-beta
    columns 4
    
    header["🏠 网站头部 - Logo | 导航 | 搜索 | 用户"]:4
    
    nav["📑 导航菜单"]:4
    
    sidebar["📚 侧边栏<br/>- 分类<br/>- 标签<br/>- 归档"]:1
    content["📝 主内容区域"]:2
    ads["📢 广告"]:1
    
    footer["📞 页脚 - 版权 | 联系方式 | 友情链接"]:4
    
    style header fill:#1976d2,color:#fff
    style nav fill:#42a5f5,color:#fff
    style sidebar fill:#e3f2fd
    style content fill:#ffffff,stroke:#90caf9
    style ads fill:#fff3e0
    style footer fill:#37474f,color:#fff
```

### 流程模块

```mermaid
block-beta
    columns 3
    
    input<["数据输入"]>(right):1
    space:2
    
    space:3
    
    block:process["处理模块"]:3
        columns 3
        clean["数据清洗"]
        transform["数据转换"]
        validate["数据验证"]
    end
    
    space:3
    
    space:2
    output<["数据输出"]>(left):1
    
    input --> clean
    clean --> transform
    transform --> validate
    validate --> output
    
    style input fill:#c8e6c9
    style output fill:#ffcdd2
    
    classDef proc fill:#e3f2fd,stroke:#1565c0
    class clean,transform,validate proc
```

---

## 常见错误

1. **使用 beta 版本关键字**:
   ```text
   ✅ block-beta
   ❌ block
   ```

2. **columns 必须声明在块定义之前**:
   ```text
   ✅ block-beta
          columns 3
          A B C
   ```

3. **跨列数不能超过总列数**:
   ```text
   columns 3
   ✅ A:3
   ❌ A:4
   ```

4. **复合块需要 end 结束**:
   ```text
   ✅ block:name
          A B
      end
   ```

5. **空白块用 space**: 不是 `_` 或空字符串

6. **箭头块方向**: 使用 `(up)`, `(down)`, `(left)`, `(right)`
