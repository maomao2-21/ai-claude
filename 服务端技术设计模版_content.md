# 服务端技术设计模版

文档修订记录 ：
版本号
作者
修订内容
时间
0.0.1
xxx
2021-12-17
文档评审记录 ：
评审时间
评审人
问题记录
评审结论
2021-12-17
xxx
需求文档 PRD 地址：XXX
## 1.1 需求用例图

注：需求分析，避免需求遗漏
EXP：
```mermaid
flowchart LR
    %% 定义角色
    User["用户"]

    %% 定义系统边界
    subgraph Mall ["电商系统"]
        direction TB
        %% 定义5个核心用例 (使用体育场形状模拟)
        UC1(["搜索/浏览商品"])
        UC2(["加入购物车"])
        UC3(["下单结算"])
        UC4(["查看订单"])
        UC5(["登录/注册"])
    end

    %% 定义连线关系
    User --> UC5
    User --> UC1
    User --> UC2
    User --> UC3
    User --> UC4

    %% 可选：模拟用例之间的关系 (例如：下单通常需要先登录)
    %% 使用虚线表示依赖
    UC3 -.-> UC5

```

## 2.1 涉及改动范围

### 2.1.1 涉及改动的应用

EXP：、管理后台，TMS
### 2.1.2 涉及改动的原有功能影响分析

注：评估对原有功能的影响，避免研发自测和测试用例遗漏
EXP:
改动点
改动类
影响原有功能
A
XXX
- XXX
- XXX
- XXX
B
XXX
## 2.2 技术实现方案

### 2.2.1 技术实现方案时序图

EXP：
涉及到原流程的调整部分 
1、如果解释说明，使用 Note语法 标注出来；
2、高亮核心逻辑，使用背景颜色 rect rgb(252,230,202)  end 语法标注出来；
```mermaid
sequenceDiagram
    autonumber
    %% 定义参与者
    actor User as 用户
    participant App as 前端
    participant System as 后端系统
    participant Gateway as 支付网关

    %% 1. 下单阶段
    User->>App: 点击“提交订单”
    App->>System: 发送下单请求(商品ID, 数量)

    %% Note语法：标注业务逻辑
    Note right of System: 关键逻辑：<br/>先锁定库存，防止超卖

    System-->>App: 订单创建成功，返回支付Token

    %% 2. 支付阶段 (使用 rect 添加背景色高亮)
    rect rgb(235, 247, 235)
        Note over App, Gateway: 安全支付流程区域
        
        App->>Gateway: 唤起支付收银台
        User->>Gateway: 输入密码/指纹确认
        Gateway-->>App: 返回前端支付成功
        
        %% 异步通知通常是后端交互
        Gateway->>System: [异步回调] 通知支付成功
    end

    %% 3. 结果反馈
    System-->>App: 推送订单状态更新
    App-->>User: 跳转至“购买成功”页面

```

## 2.3 核心模块设计

### 2.3.1 核心模块的实现流程图（如有）

EXP：
```mermaid
flowchart TB
  A([注册/登录])-->B[输入手机号]
  B-->C{是否已注册?}
  C--是-->D[输入密码]
  C--否-->E[输入验证码]
  D-->F([注册/登录成功])
  E-->F
```

## 2.4 核心技术组件设计

### 2.4.1 数据库设计（如有）

- 数据库ER图
- 数据库表设计
- 对数仓影响评估
### 2.4.2 缓存设计（如有）

- 缓存实现方式（内存/redis/xx）
- 缓存内容格式
### 2.4.3 消息交互设计（如有）

- Topic、Group
- 消息内容格式
### 2.4.4 定时任务设计（如有）

- 定时任务调度周期
### 2.4.5 搜索引擎设计（如有）

### 2.4.6 文件存储设计（如有）

## 2.5 服务端接口声明

注：
- 包含新增接口/修改原接口声明，修改原接口的需要注明修改的内容和影响评估；
- 涉及到核心底层应用的接口调整必须 明确接口定义；
- xianmu-authentication、xianmu-usercenter、item-center、marketing-center、order-center、goods-center、summerfarm-wnc、summerfarm-inventory-center、sf-mall-engine、message-center、common-service、open-platform
EXP：
新增接口：
围栏接口 FenceService
```
/**
    * 查询围栏信息
    */
AjaxResult selectFence(FenceVO fenceVo,Integer pageIndex,Integer pageSize);
```

修改接口：
围栏接口 FenceService
1、修改内容：
- 入参调整：
- 返回值调整：
- 逻辑调整：
2、影响评估：
```
/**
    * 查询围栏信息
    */
AjaxResult selectFence(FenceVO fenceVo,Integer pageIndex,Integer pageSize);
```

##  前后端交互接口定义

注：
- 接口定义在apifox： https://app.apifox.com/main
- 需要完整列出本次需求涉及到的接口（原有/新增/修改）
EXP:
一级模块
接口名
接口权限定义
apifox地址
接口说明（修改接口附上具体修改字段）
A
XXX
已有接口，直接调用
XXX
原有接口，新增XXX
B
XXX
新增接口
## 2.7 分支名（方便测试同学部署流水线）

EXP：**/**/ cms_1.0 「前后端代码使用相同的最后一级分支名，*/*/的部分可以不同」
## 3.1 性能需求

性能需求和性能风险评估
## 4.1 数据处理方案

### 4.1.1 存量数据处理方案（如有）

### 4.1.2 数据初始化方案（如有）

## 4.2 风险评估&监控方案

### 4.2.1 和其他未上线的需求是否有相同变更部分

## 4.3 上线方案

注：变更内容和变更顺序 & 回滚方案
## 4.4、Check List

评审前自查，评审时复核。
注：工作分工+工作量评估；
模块
功能
负责人
人时
[图表]