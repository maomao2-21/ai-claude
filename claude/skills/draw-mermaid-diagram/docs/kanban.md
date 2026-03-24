# Kanban 看板图

## 概述

| 属性 | 值 |
|------|-----|
| **关键字** | `kanban` |
| **用途** | 任务管理、敏捷开发、工作流程可视化 |
| **Note 支持** | ❌ 不支持 |
| **颜色支持** | ✅ 通过元数据自定义 |

---

## 基础语法

### 声明方式

```mermaid
kanban
    待办
        task1[任务1]
        task2[任务2]
    进行中
        task3[任务3]
    已完成
        task4[任务4]
```

---

## 列定义

### 基本列

```mermaid
kanban
    Backlog
    Todo
    InProgress
    Done
```

### 带任务的列

```mermaid
kanban
    Backlog
        item1[需求分析]
        item2[技术调研]
    Todo
        item3[开发任务1]
    InProgress
        item4[开发任务2]
    Done
        item5[已完成任务]
```

---

## 任务定义

### 基本任务

```mermaid
kanban
    待办事项
        task1[编写文档]
        task2[代码审查]
        task3[修复Bug]
```

### 任务语法

```text
任务ID[任务标题]
```

---

## 任务元数据 ⭐

### 添加元数据

```mermaid
kanban
    待办
        task1[重要任务]
        @{ ticket: PROJ-123 }
        @{ assigned: 张三 }
        @{ priority: high }
```

### 支持的元数据键

| 键 | 说明 | 示例 |
|------|------|------|
| `ticket` | 工单编号 | `PROJ-123` |
| `assigned` | 负责人 | `张三` |
| `priority` | 优先级 | `high`, `medium`, `low` |

### 元数据语法

```text
任务ID[任务标题]
@{ key: value }
```

---

## 完整示例

### 敏捷开发看板

```mermaid
kanban
    Backlog[待办]
        story1[用户登录功能]
        @{ ticket: US-001 }
        @{ priority: high }
        
        story2[商品搜索优化]
        @{ ticket: US-002 }
        @{ priority: medium }
        
        story3[支付流程改进]
        @{ ticket: US-003 }
        @{ priority: high }
    
    Todo[本迭代]
        task1[登录页面开发]
        @{ ticket: TASK-001 }
        @{ assigned: 开发A }
        
        task2[登录API开发]
        @{ ticket: TASK-002 }
        @{ assigned: 开发B }
    
    InProgress[进行中]
        task3[单元测试编写]
        @{ ticket: TASK-003 }
        @{ assigned: 测试A }
    
    Review[代码审查]
        task4[登录逻辑审查]
        @{ ticket: TASK-004 }
        @{ assigned: Tech Lead }
    
    Done[已完成]
        task5[需求文档]
        @{ ticket: DOC-001 }
```

### 项目管理看板

```mermaid
kanban
    Idea[创意池]
        i1[新功能A]
        i2[优化建议B]
        i3[用户反馈C]
    
    Planning[规划中]
        p1[Q2迭代计划]
        @{ priority: high }
        p2[技术债清理]
        @{ priority: medium }
    
    Development[开发中]
        d1[后端开发]
        @{ assigned: 后端组 }
        d2[前端开发]
        @{ assigned: 前端组 }
    
    Testing[测试中]
        t1[功能测试]
        @{ assigned: QA组 }
    
    Release[待发布]
        r1[版本1.2.0]
        @{ priority: high }
    
    Completed[已上线]
        c1[版本1.1.0]
```

### 个人任务管理

```mermaid
kanban
    今日待办
        t1[晨会]
        @{ priority: high }
        t2[代码审查]
        @{ priority: medium }
        t3[文档更新]
        @{ priority: low }
    
    进行中
        t4[功能开发]
        @{ ticket: DEV-100 }
    
    等待中
        t5[等待反馈]
        t6[等待设计稿]
    
    已完成
        t7[需求评审]
        t8[技术方案]
```

### Bug 跟踪看板

```mermaid
kanban
    New[新建]
        bug1[登录失败问题]
        @{ ticket: BUG-001 }
        @{ priority: high }
        
        bug2[页面样式错乱]
        @{ ticket: BUG-002 }
        @{ priority: medium }
    
    Analyzing[分析中]
        bug3[性能问题排查]
        @{ ticket: BUG-003 }
        @{ assigned: 开发A }
    
    Fixing[修复中]
        bug4[内存泄漏修复]
        @{ ticket: BUG-004 }
        @{ assigned: 开发B }
    
    Testing[验证中]
        bug5[支付异常]
        @{ ticket: BUG-005 }
        @{ assigned: 测试A }
    
    Closed[已关闭]
        bug6[已修复Bug]
        @{ ticket: BUG-006 }
```

---

## 配置选项

### 基本配置

```mermaid
%%{init: {"kanban": {"ticketBaseUrl": "https://jira.example.com/browse/"}}}%%
kanban
    Todo
        task1[任务]
        @{ ticket: PROJ-123 }
```

| 参数 | 说明 |
|------|------|
| `ticketBaseUrl` | 工单链接前缀 |

---

## 常见错误

1. **列名不能有空格** (或使用方括号):
   ```text
   ✅ InProgress
   ✅ InProgress[进行中]
   ❌ In Progress
   ```

2. **任务必须在列下缩进**:
   ```text
   ✅ 列名
          task1[任务]
   ```

3. **元数据紧跟任务**:
   ```text
   ✅ task1[任务]
      @{ priority: high }
   ❌ @{ priority: high }
      task1[任务]
   ```

4. **元数据格式**:
   ```text
   ✅ @{ key: value }
   ❌ @{key:value}
   ❌ { key: value }
   ```

5. **任务ID要唯一**:
   ```text
   ✅ task1[任务1]
      task2[任务2]
   ❌ task1[任务1]
      task1[任务2]  # ID 重复
   ```
