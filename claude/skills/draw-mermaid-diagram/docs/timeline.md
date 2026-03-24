# Timeline 时间轴

## 概述

| 属性 | 值 |
|------|-----|
| **关键字** | `timeline` |
| **用途** | 历史事件、里程碑、项目进度、版本发布 |
| **Note 支持** | ❌ 不支持 |
| **颜色支持** | ✅ Section 自动着色 / Theme 变量 |

---

## 基础语法

### 声明方式

```mermaid
timeline
    title 项目时间线
    2024-01 : 项目启动
    2024-03 : 需求完成
    2024-06 : 开发完成
    2024-08 : 正式上线
```

---

## 基本元素

### 标题 title

```mermaid
timeline
    title 公司发展史
    2020 : 公司成立
    2022 : A轮融资
    2024 : 上市
```

### 时间点和事件

```mermaid
timeline
    2020年1月 : 创意诞生
    2020年6月 : 产品原型
    2021年1月 : MVP上线
```

**语法**: `时间点 : 事件描述`

### 多事件时间点

```mermaid
timeline
    2024-Q1 : 完成需求分析
           : 完成系统设计
           : 完成技术选型
    2024-Q2 : 核心功能开发
           : 单元测试
    2024-Q3 : 集成测试
           : 性能优化
           : 安全加固
```

---

## 分区 Section ⭐

```mermaid
timeline
    title 版本发布历史
    
    section v1.x
        2023-01 : v1.0 初始版本
        2023-03 : v1.1 bug修复
        2023-06 : v1.2 性能优化
        
    section v2.x
        2023-09 : v2.0 重构上线
        2023-12 : v2.1 新功能
        
    section v3.x
        2024-03 : v3.0 全新架构
        2024-06 : v3.1 AI功能
```

> 每个 section 会自动使用不同颜色

---

## 文本换行

### 自动换行

长文本会自动换行

### 强制换行

```mermaid
timeline
    title 项目进度
    2024-01 : 需求分析<br>用户调研<br>竞品分析
    2024-02 : 系统设计
```

使用 `<br>` 强制换行

---

## 主题与颜色 ⭐

### 使用主题

```mermaid
%%{init: { 'theme': 'forest' } }%%
timeline
    title Forest主题
    2024-01 : 事件1
    2024-02 : 事件2
    2024-03 : 事件3
```

**可用主题**: `default`, `forest`, `dark`, `neutral`, `base`

### 禁用多色模式

```mermaid
%%{init: { 'timeline': {'disableMulticolor': true} } }%%
timeline
    title 单色模式
    2024-01 : 事件1
    2024-02 : 事件2
    2024-03 : 事件3
```

### 自定义颜色

```mermaid
%%{init: { 'theme': 'base', 'themeVariables': {
    'cScale0': '#e3f2fd',
    'cScale1': '#fff3e0',
    'cScale2': '#e8f5e9',
    'cScaleLabel0': '#1565c0',
    'cScaleLabel1': '#ef6c00',
    'cScaleLabel2': '#2e7d32'
}}}%%
timeline
    title 自定义颜色
    section 阶段1
        事件A : 描述A
    section 阶段2
        事件B : 描述B
    section 阶段3
        事件C : 描述C
```

---

## 完整示例

### 产品发展史

```mermaid
timeline
    title 产品发展历程
    
    section 探索期
        2020-01 : 创意诞生
                : 市场调研
        2020-06 : 原型设计
                : 用户访谈
        2020-12 : MVP开发
                : 内测启动
    
    section 验证期
        2021-03 : 公测上线
                : 种子用户100人
        2021-06 : 快速迭代
                : DAU突破1000
        2021-12 : 产品打磨
                : 完成PMF验证
    
    section 增长期
        2022-03 : 融资A轮
                : 团队扩张
        2022-06 : 用户增长
                : DAU突破10万
        2022-12 : 商业化探索
                : 首次盈利
    
    section 成熟期
        2023-06 : 融资B轮
                : 国际化启动
        2024-01 : DAU破百万
                : 行业领先
```

### 技术演进

```mermaid
timeline
    title Java版本演进
    
    section 早期版本
        1996 : JDK 1.0 发布
        1997 : JDK 1.1 内部类、JDBC
        1998 : J2SE 1.2 Swing、集合框架
        
    section J2SE时代
        2000 : J2SE 1.3 HotSpot JVM
        2002 : J2SE 1.4 正则表达式、NIO
        2004 : J2SE 5.0 泛型、注解、枚举
        
    section Java SE时代
        2006 : Java SE 6 脚本引擎
        2011 : Java SE 7 try-with-resources
        2014 : Java SE 8 Lambda、Stream API
        
    section 现代化时代
        2017 : Java 9 模块化
        2018 : Java 11 LTS
        2021 : Java 17 LTS
        2023 : Java 21 LTS 虚拟线程
```

### 项目进度

```mermaid
timeline
    title Q1开发计划
    
    section 1月
        第1周 : 需求评审
               : 技术方案设计
        第2周 : 数据库设计
               : 接口设计
        第3周 : 核心模块开发
        第4周 : 单元测试编写
    
    section 2月
        第1周 : 功能模块开发
        第2周 : 继续开发
               : 代码Review
        第3周 : 集成测试
        第4周 : Bug修复
    
    section 3月
        第1周 : 性能测试
               : 安全扫描
        第2周 : 优化调整
        第3周 : UAT测试
        第4周 : 生产发布
```

### 里程碑事件

```mermaid
%%{init: { 'theme': 'forest' } }%%
timeline
    title 🚀 创业里程碑
    
    section 种子轮
        2020.01 : 💡 创意诞生
        2020.03 : 👥 联合创始团队组建
        2020.06 : 🏢 公司注册成立
        2020.09 : 💰 天使轮融资200万
        
    section 天使轮
        2021.01 : 📱 产品1.0上线
        2021.06 : 👤 用户突破1万
        2021.12 : 💰 Pre-A轮500万
        
    section A轮
        2022.06 : 🌟 用户突破10万
        2022.09 : 💰 A轮融资2000万
        2022.12 : 👥 团队扩张至50人
        
    section B轮
        2023.06 : 🎯 用户突破100万
        2023.12 : 💰 B轮融资1亿
        2024.06 : 🌏 开启国际化
```

---

## 常见错误

1. **时间点和事件用冒号分隔**:
   ```text
   ✅ 2024-01 : 事件描述
   ❌ 2024-01 事件描述
   ```

2. **多事件需要对齐缩进**:
   ```text
   ✅ 2024-01 : 事件1
              : 事件2
              : 事件3
   ```

3. **Section 名称不能为空**:
   ```text
   ✅ section 阶段名称
   ❌ section
   ```

4. **时间点格式灵活**: 可以是任意文本
   ```text
   ✅ 2024-01
   ✅ 2024年1月
   ✅ Q1
   ✅ 第一周
   ```

5. **换行使用 `<br>`**:
   ```text
   ✅ 2024-01 : 事件1<br>事件2
   ```

6. **避免特殊字符**: 如需使用建议用引号包裹
