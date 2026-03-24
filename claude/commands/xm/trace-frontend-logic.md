---
description: "追踪前端业务逻辑判断条件，分析关键字段来源，输出后端接口映射表"
allowed-tools: ["Read(*)", "Glob(*)", "Grep(*)", "Bash(ls:*)", "Bash(find:*)", "Bash(grep:*)", "Bash(cat:*)", "AskUserQuestion", "Skill(feishu-doc-write:*)"]
---

# 前端逻辑追踪命令

## 功能说明

帮助后端开发人员理解前端业务判断逻辑，快速定位每个判断条件对应的后端接口和字段。

## 使用方法

```bash
/xm:trace-frontend-logic

# 然后描述要分析的业务逻辑，例如：
# - 什么样的订单可以发起极速售后？
# - 什么情况下会显示"立即支付"按钮？
# - 用户在什么条件下可以使用优惠券？
```

## 标准输出格式

### 一、业务规则

将判断条件转换为清晰的业务规则，说明各条件之间的逻辑关系（AND/OR）。

### 二、接口与字段映射表（核心输出）

**必须按此格式输出：**

| 条件 | 后端接口 | 字段路径 | 值说明 |
|------|----------|----------|--------|
| xxx | `POST /xxx/xxx` | `data.xxx.xxx` | xxx |

**字段说明：**
- **条件**：业务判断条件
- **后端接口**：HTTP方法 + 接口路径（如 `GET /user/info`）
- **字段路径**：完整的响应字段路径（如 `data.user.status`）
- **值说明**：字段的取值含义

### 三、数据流向（可选）

关键字段如何从后端传递到判断逻辑：
```
接口返回 → 存储/传递 → 判断使用
```

### 四、接口依赖汇总

列出功能依赖的所有后端接口及关键字段。

### 五、询问用户

**分析完成后，必须询问用户是否需要将结果上传到飞书云文档：**

使用 `AskUserQuestion` 工具询问：
```
是否需要将此分析结果上传到飞书云文档？
选项：
- Yes - 上传到飞书
- No - 不上传
```

如果用户选择 Yes，调用 `/feishu-doc-write` skill 将分析结果以 Markdown 格式上传到飞书云文档。

## 输出示例

### 示例：极速售后功能

#### 一、业务规则

订单发起极速售后需**同时满足**以下条件：

1. ✅ 用户是会员（`remainAmount > 0`）
2. ✅ 订单已到货（`deliveryed` 为真）
3. ✅ 会员余额充足（`remainAmount >= 售后金额`）
4. ✅ 配送已完成（`deliveryStatus === 2`）

**逻辑关系**：条件1 AND 条件2 AND 条件3 AND 条件4

#### 二、接口与字段映射表

| 条件 | 后端接口 | 字段路径 | 值说明 |
|------|----------|----------|--------|
| 是否会员 | `GET /merchant/member-select` | `data.remainAmount` | >0表示有余额 |
| 订单已到货 | `GET /after-sale/deliveryStatus` | `data.delivery` | 1=已到货, 0=未到货 |
| 配送状态 | `POST /order/query/detail/orderNo` | `data.orderVO.deliveryStatus` | 2=已配送完成 |
| 商品类型 | `POST /order/query/detail/orderNo` | `data.orderVO.orderItems[].type` | 4=生鲜类商品 |
| 余额验证 | `POST /after-sale/afterSaleMoney` | `data` | 返回应退款金额 |

#### 三、数据流向

1. **会员余额**：`GET /merchant/member-select` → Vuex Store → 组件判断
2. **到货状态**：`GET /after-sale/deliveryStatus` → 组件判断
3. **配送状态**：`POST /order/query/detail/orderNo` → Vuex Store → 路由传递 → 组件判断
4. **商品类型**：`POST /order/query/detail/orderNo` → Vuex Store → 组件判断
5. **售后金额**：`POST /after-sale/afterSaleMoney` → 组件计算 `isShowType`

#### 四、接口依赖汇总

功能依赖以下接口：
1. `GET /merchant/member-select` - 返回 `data.remainAmount`（会员余额）
2. `GET /after-sale/deliveryStatus` - 返回 `data.delivery`（到货状态）
3. `POST /order/query/detail/orderNo` - 返回 `data.orderVO.deliveryStatus`（配送状态）和 `data.orderVO.orderItems[].type`（商品类型）
4. `POST /after-sale/afterSaleMoney` - 返回应退款金额

---

**是否需要将此分析结果上传到飞书云文档？**
- Yes - 上传到飞书
- No - 不上传

## 使用场景

1. 了解某功能依赖哪些接口字段
2. 接口变更前评估影响范围
3. Bug 排查，定位数据问题
4. 前后端对齐业务逻辑

## 注意事项

**重要提示：**
1. **必须输出接口与字段映射表**，格式为标准 Markdown 表格
2. **简化输出**，避免过多技术细节（Vuex、mapGetters等）
3. **突出接口映射表**，这是核心输出
4. **必须在最后询问用户**是否上传到飞书
5. 如果用户选择上传，调用 `/feishu-doc-write` skill
