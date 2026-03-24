# Requirement Diagram 需求图

## 概述

| 属性 | 值 |
|------|-----|
| **关键字** | `requirementDiagram` |
| **用途** | 需求追溯、需求关系、系统元素关联 |
| **Note 支持** | ❌ 不支持 |
| **颜色支持** | ✅ `style` + `classDef` |

---

## 基础语法

### 声明方式

```mermaid
requirementDiagram
    requirement user_login {
        id: REQ-001
        text: Users can login with username and password
        risk: medium
        verifymethod: test
    }
    
    element login_module {
        type: module
    }
    
    login_module - satisfies -> user_login
```

---

## 需求定义

### 需求类型

```mermaid
requirementDiagram
    requirement 基本需求 {
        id: REQ-001
        text: 基本需求描述
    }
    
    functionalRequirement 功能需求 {
        id: REQ-002
        text: 功能需求描述
    }
    
    interfaceRequirement 接口需求 {
        id: REQ-003
        text: 接口需求描述
    }
    
    performanceRequirement 性能需求 {
        id: REQ-004
        text: 性能需求描述
    }
    
    physicalRequirement 物理需求 {
        id: REQ-005
        text: 物理需求描述
    }
    
    designConstraint 设计约束 {
        id: REQ-006
        text: 设计约束描述
    }
```

### 需求类型速查表

| 类型 | 说明 |
|------|------|
| `requirement` | 通用需求 |
| `functionalRequirement` | 功能需求 |
| `interfaceRequirement` | 接口需求 |
| `performanceRequirement` | 性能需求 |
| `physicalRequirement` | 物理需求 |
| `designConstraint` | 设计约束 |

### 需求属性

```mermaid
requirementDiagram
    requirement 完整需求 {
        id: REQ-001
        text: 这是需求的详细描述文本
        risk: high
        verifymethod: inspection
    }
```

**属性说明**:

| 属性 | 说明 | 可选值 |
|------|------|--------|
| `id` | 需求唯一标识 | 任意文本 |
| `text` | 需求描述 | 任意文本 |
| `risk` | 风险等级 | `low`, `medium`, `high` |
| `verifymethod` | 验证方法 | `analysis`, `demonstration`, `inspection`, `test` |

---

## 元素定义

### 元素语法

```mermaid
requirementDiagram
    element 系统模块 {
        type: module
    }
    
    element 设计组件 {
        type: component
    }
    
    element 测试用例 {
        type: testCase
    }
```

### 元素类型

| 类型 | 说明 |
|------|------|
| `module` | 模块 |
| `component` | 组件 |
| `simulation` | 仿真 |
| `testCase` | 测试用例 |

### 元素属性

```mermaid
requirementDiagram
    element 用户模块 {
        type: module
        docRef: design-doc-001
    }
```

---

## 关系定义

### 关系类型

```mermaid
requirementDiagram
    requirement 父需求 {
        id: REQ-001
        text: 父需求描述
    }
    
    requirement 子需求 {
        id: REQ-002
        text: 子需求描述
    }
    
    element 模块A {
        type: module
    }
    
    element 测试用例 {
        type: testCase
    }
    
    父需求 - contains -> 子需求
    模块A - satisfies -> 父需求
    测试用例 - verifies -> 父需求
```

### 关系类型速查表

| 关系 | 语法 | 说明 |
|------|------|------|
| 包含 | `- contains ->` | 需求包含子需求 |
| 派生 | `- derives ->` | 需求派生自另一需求 |
| 满足 | `- satisfies ->` | 元素满足需求 |
| 验证 | `- verifies ->` | 元素验证需求 |
| 精化 | `- refines ->` | 需求精化另一需求 |
| 追踪 | `- traces ->` | 需求追踪到另一需求 |
| 复制 | `- copies ->` | 需求复制另一需求 |

---

## 设置方向

```mermaid
requirementDiagram
    direction LR
    
    requirement A {
        id: REQ-A
        text: 需求A
    }
    
    element B {
        type: module
    }
    
    B - satisfies -> A
```

---

## 样式与颜色 ⭐

### style 直接样式

```mermaid
requirementDiagram
    requirement 需求1 {
        id: REQ-001
        text: 重要需求
        risk: high
    }
    
    element 模块1 {
        type: module
    }
    
    模块1 - satisfies -> 需求1
    
    style 需求1 fill:#ffebee,stroke:#c62828
    style 模块1 fill:#e3f2fd,stroke:#1565c0
```

### classDef 类定义

```mermaid
requirementDiagram
    requirement 高风险需求 {
        id: REQ-001
        text: 描述
        risk: high
    }
    
    requirement 低风险需求 {
        id: REQ-002
        text: 描述
        risk: low
    }
    
    高风险需求 - contains -> 低风险需求
    
    classDef highRisk fill:#ffebee,stroke:#c62828
    classDef lowRisk fill:#e8f5e9,stroke:#2e7d32
    
    class 高风险需求 highRisk
    class 低风险需求 lowRisk
```

---

## 完整示例

### 用户管理需求追溯

```mermaid
requirementDiagram
    
    requirement 用户管理系统 {
        id: REQ-100
        text: 系统应提供完整的用户管理功能
        risk: high
        verifymethod: test
    }
    
    functionalRequirement 用户注册 {
        id: REQ-101
        text: 用户可以通过手机号或邮箱注册账号
        risk: medium
        verifymethod: test
    }
    
    functionalRequirement 用户登录 {
        id: REQ-102
        text: 用户可以使用账号密码登录系统
        risk: high
        verifymethod: test
    }
    
    functionalRequirement 密码重置 {
        id: REQ-103
        text: 用户可以通过邮箱重置密码
        risk: medium
        verifymethod: test
    }
    
    performanceRequirement 登录性能 {
        id: REQ-104
        text: 登录响应时间不超过2秒
        risk: low
        verifymethod: demonstration
    }
    
    interfaceRequirement 第三方登录 {
        id: REQ-105
        text: 支持微信、支付宝等第三方登录
        risk: medium
        verifymethod: test
    }
    
    element 用户模块 {
        type: module
    }
    
    element 认证服务 {
        type: component
    }
    
    element 登录测试 {
        type: testCase
    }
    
    element 注册测试 {
        type: testCase
    }
    
    用户管理系统 - contains -> 用户注册
    用户管理系统 - contains -> 用户登录
    用户管理系统 - contains -> 密码重置
    用户登录 - derives -> 登录性能
    用户登录 - derives -> 第三方登录
    
    用户模块 - satisfies -> 用户管理系统
    认证服务 - satisfies -> 用户登录
    认证服务 - satisfies -> 第三方登录
    
    登录测试 - verifies -> 用户登录
    登录测试 - verifies -> 登录性能
    注册测试 - verifies -> 用户注册
```

### 支付系统需求

```mermaid
requirementDiagram
    direction LR
    
    requirement 支付系统 {
        id: PAY-001
        text: 提供安全可靠的支付服务
        risk: high
    }
    
    functionalRequirement 支付渠道 {
        id: PAY-002
        text: 支持多种支付渠道
        risk: medium
    }
    
    performanceRequirement 支付性能 {
        id: PAY-003
        text: 支付成功率不低于99.9%
        risk: high
    }
    
    designConstraint 安全合规 {
        id: PAY-004
        text: 符合PCI DSS安全标准
        risk: high
    }
    
    支付系统 - contains -> 支付渠道
    支付系统 - contains -> 支付性能
    支付系统 - contains -> 安全合规
    
    element 支付网关 {
        type: component
    }
    
    element 风控系统 {
        type: component
    }
    
    支付网关 - satisfies -> 支付渠道
    支付网关 - satisfies -> 支付性能
    风控系统 - satisfies -> 安全合规
    
    style 支付系统 fill:#e8f5e9,stroke:#2e7d32
    style 安全合规 fill:#ffebee,stroke:#c62828
```

---

## 常见错误

1. **需求/元素名称不能有空格**:
   ```text
   ✅ requirement 用户登录 { ... }
   ❓ 如果有空格，确保整体用引号
   ```

2. **关系箭头格式**:
   ```text
   ✅ A - satisfies -> B
   ❌ A -> B
   ❌ A -satisfies-> B
   ```

3. **属性值对齐**: 属性之间需要换行

4. **risk 值必须是**: `low`, `medium`, `high`

5. **verifymethod 值必须是**: `analysis`, `demonstration`, `inspection`, `test`

6. **大括号格式**: 起始 `{` 要在同一行
   ```text
   ✅ requirement 名称 {
          id: xxx
      }
   ```
