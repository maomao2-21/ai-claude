# State Diagram 状态图

## 概述

| 属性 | 值 |
|------|-----|
| **关键字** | `stateDiagram-v2` (推荐) 或 `stateDiagram` |
| **用途** | 状态机、生命周期、工作流状态、订单状态 |
| **Note 支持** | ✅ `note right of` / `note left of` |
| **颜色支持** | ✅ `classDef` 样式类 |

---

## 基础语法

### 声明方式

```mermaid
stateDiagram-v2
    [*] --> Active
    Active --> Inactive
    Inactive --> [*]
```

> 推荐使用 `stateDiagram-v2`，功能更完整

---

## 状态定义

### 简单状态

```mermaid
stateDiagram-v2
    state1
    state2
    state1 --> state2
```

### 带描述的状态

```mermaid
stateDiagram-v2
    state "等待支付" as Pending
    state "已支付" as Paid
    Pending --> Paid
```

### 使用冒号描述

```mermaid
stateDiagram-v2
    s1 : 待审核状态
    s2 : 已通过状态
    s1 --> s2
```

---

## 开始和结束状态

```mermaid
stateDiagram-v2
    [*] --> Draft
    Draft --> Submitted
    Submitted --> Approved
    Submitted --> Rejected
    Approved --> [*]
    Rejected --> [*]
```

- `[*]` 在开头表示**开始状态**
- `[*]` 在结尾表示**结束状态**

---

## 状态转换

### 基本转换

```mermaid
stateDiagram-v2
    StateA --> StateB
```

### 带标签的转换

```mermaid
stateDiagram-v2
    Draft --> Submitted: 提交审核
    Submitted --> Approved: 审核通过
    Submitted --> Rejected: 审核拒绝
```

---

## 复合状态 Composite State

```mermaid
stateDiagram-v2
    [*] --> Processing
    
    state Processing {
        [*] --> Validating
        Validating --> Executing
        Executing --> [*]
    }
    
    Processing --> Completed
    Completed --> [*]
```

### 嵌套复合状态

```mermaid
stateDiagram-v2
    [*] --> Outer
    
    state Outer {
        [*] --> Inner1
        
        state Inner1 {
            [*] --> SubState1
            SubState1 --> SubState2
            SubState2 --> [*]
        }
        
        Inner1 --> Inner2
        Inner2 --> [*]
    }
    
    Outer --> [*]
```

---

## 选择 Choice

```mermaid
stateDiagram-v2
    [*] --> CheckBalance
    
    state check_balance <<choice>>
    
    CheckBalance --> check_balance
    check_balance --> Approved: 余额充足
    check_balance --> Rejected: 余额不足
    
    Approved --> [*]
    Rejected --> [*]
```

### 选择语法

```text
state 状态名 <<choice>>
```

---

## 分叉和汇合 Fork/Join

```mermaid
stateDiagram-v2
    [*] --> Start
    
    state fork_state <<fork>>
    state join_state <<join>>
    
    Start --> fork_state
    fork_state --> Task1
    fork_state --> Task2
    fork_state --> Task3
    
    Task1 --> join_state
    Task2 --> join_state
    Task3 --> join_state
    
    join_state --> End
    End --> [*]
```

---

## 并发 Concurrency

```mermaid
stateDiagram-v2
    [*] --> Active
    
    state Active {
        [*] --> SubState1
        SubState1 --> SubState2
        SubState2 --> [*]
        --
        [*] --> SubState3
        SubState3 --> SubState4
        SubState4 --> [*]
    }
    
    Active --> [*]
```

> 使用 `--` 分隔并发区域

---

## Note 注释 ⭐

### 右侧注释

```mermaid
stateDiagram-v2
    [*] --> Active
    Active --> Inactive
    
    note right of Active
        这是活跃状态
        可以执行操作
    end note
```

### 左侧注释

```mermaid
stateDiagram-v2
    [*] --> Pending
    Pending --> Processing
    
    note left of Pending: 等待处理中
```

### 单行注释

```mermaid
stateDiagram-v2
    [*] --> Running
    note right of Running: 程序运行中
```

### Note 语法

```text
%% 多行注释
note right of 状态名
    注释内容第一行
    注释内容第二行
end note

%% 单行注释
note right of 状态名: 注释内容
note left of 状态名: 注释内容
```

---

## 样式与颜色 ⭐

### classDef 定义样式

```mermaid
stateDiagram-v2
    [*] --> Active
    Active --> Warning
    Warning --> Error
    Error --> [*]
    
    classDef normalState fill:#e8f5e9,stroke:#2e7d32
    classDef warningState fill:#fff3e0,stroke:#ef6c00
    classDef errorState fill:#ffebee,stroke:#c62828,color:#fff
    
    class Active normalState
    class Warning warningState
    class Error errorState
```

### classDef 语法

```text
classDef 样式名 fill:颜色,stroke:边框色,stroke-width:边框宽,color:文字色

class 状态名 样式名
```

### 常用样式属性

| 属性 | 说明 | 示例 |
|------|------|------|
| `fill` | 填充色 | `fill:#e8f5e9` |
| `stroke` | 边框色 | `stroke:#2e7d32` |
| `stroke-width` | 边框宽度 | `stroke-width:2px` |
| `color` | 文字颜色 | `color:#ffffff` |
| `font-weight` | 文字粗细 | `font-weight:bold` |

---

## 设置方向

```mermaid
stateDiagram-v2
    direction LR
    [*] --> A --> B --> C --> [*]
```

| 方向 | 说明 |
|------|------|
| `TB` | 从上到下 (默认) |
| `BT` | 从下到上 |
| `LR` | 从左到右 |
| `RL` | 从右到左 |

---

## 完整示例

### 订单状态机

```mermaid
stateDiagram-v2
    direction LR
    
    [*] --> Created: 创建订单
    
    state Created {
        [*] --> WaitingPayment
        WaitingPayment --> PaymentTimeout: 超时
        WaitingPayment --> Paid: 支付成功
    }
    
    Created --> Cancelled: 取消订单
    
    state payment_check <<choice>>
    Paid --> payment_check
    payment_check --> Confirmed: 金额正确
    payment_check --> Refunding: 金额异常
    
    Confirmed --> Shipping: 发货
    Shipping --> Delivered: 签收
    Delivered --> Completed: 确认收货
    
    Completed --> [*]
    Cancelled --> [*]
    Refunding --> Cancelled
    PaymentTimeout --> Cancelled
    
    note right of Created
        订单创建阶段
        等待用户支付
    end note
    
    note right of Shipping: 物流配送中
    
    classDef created fill:#e3f2fd,stroke:#1565c0
    classDef success fill:#e8f5e9,stroke:#2e7d32
    classDef warning fill:#fff3e0,stroke:#ef6c00
    classDef error fill:#ffebee,stroke:#c62828
    
    class Created created
    class Confirmed,Shipping,Delivered,Completed success
    class WaitingPayment,Refunding warning
    class Cancelled,PaymentTimeout error
```

### 线程生命周期

```mermaid
stateDiagram-v2
    [*] --> New: 创建线程
    
    New --> Runnable: start()
    
    state Runnable {
        [*] --> Ready
        Ready --> Running: 获取CPU
        Running --> Ready: 时间片用完
    }
    
    Running --> Blocked: 等待锁
    Blocked --> Ready: 获得锁
    
    Running --> Waiting: wait()
    Waiting --> Ready: notify()
    
    Running --> TimedWaiting: sleep()
    TimedWaiting --> Ready: 时间到
    
    Running --> Terminated: 执行完毕
    Terminated --> [*]
    
    note right of New: 线程对象已创建
    note right of Runnable: 可运行状态
    note right of Terminated: 线程结束
    
    classDef active fill:#c8e6c9,stroke:#2e7d32
    classDef waiting fill:#fff9c4,stroke:#f9a825
    classDef terminated fill:#ffcdd2,stroke:#c62828
    
    class Runnable active
    class Blocked,Waiting,TimedWaiting waiting
    class Terminated terminated
```

---

## 常见错误

1. **版本选择**: 推荐使用 `stateDiagram-v2`
   ```text
   ✅ stateDiagram-v2
   ⚠️ stateDiagram  # 旧版本，功能有限
   ```

2. **开始/结束符号**: 使用 `[*]`，不是 `(*)` 或 `*`

3. **Note 只支持 right of / left of**: 不支持 `over`
   ```text
   ✅ note right of State
   ✅ note left of State
   ❌ note over State
   ```

4. **classDef 限制**: 不能应用于 `[*]` 开始/结束状态

5. **复合状态嵌套**: 复合状态内也可以有 `[*]` 表示内部开始/结束

6. **状态名避免空格**: 使用下划线或驼峰命名
   ```text
   ✅ wait_payment
   ✅ WaitPayment
   ❌ wait payment
   ```
