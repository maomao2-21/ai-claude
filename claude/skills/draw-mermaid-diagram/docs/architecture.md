# Architecture Diagram 架构图

## 概述

| 属性 | 值 |
|------|-----|
| **关键字** | `architecture-beta` |
| **用途** | 云架构、系统设计、基础设施图 |
| **Note 支持** | ❌ 不支持 |
| **颜色支持** | ✅ 通过图标和分组 |
| **版本要求** | v11.1.0+ |

---

## 基础语法

### 声明方式

```mermaid
architecture-beta
    group api(cloud)[API]

    service db(database)[Database] in api
    service disk1(disk)[Storage] in api
    service disk2(disk)[Storage] in api
    service server(server)[Server] in api

    db:L -- R:server
    disk1:T -- B:server
    disk2:T -- B:db
```

---

## 分组 Group

### 基本分组

```mermaid
architecture-beta
    group cloud[云平台]
```

### 带图标的分组

```mermaid
architecture-beta
    group cloud(cloud)[云平台]
```

### 嵌套分组

```mermaid
architecture-beta
    group cloud(cloud)[云平台]
    group vpc(cloud)[VPC] in cloud
    
    service server(server)[服务器] in vpc
```

---

## 服务 Service

### 基本服务

```mermaid
architecture-beta
    service webapp[Web应用]
```

### 带图标的服务

```mermaid
architecture-beta
    service webapp(server)[Web应用]
    service db(database)[数据库]
    service disk(disk)[存储]
```

### 服务在分组内

```mermaid
architecture-beta
    group cloud[云平台]
    
    service webapp(server)[Web应用] in cloud
    service db(database)[数据库] in cloud
```

---

## 图标 ⭐

### 内置图标

| 图标名 | 说明 |
|--------|------|
| `cloud` | 云 |
| `server` | 服务器 |
| `database` | 数据库 |
| `disk` | 磁盘/存储 |
| `internet` | 互联网 |

### 使用图标

```mermaid
architecture-beta
    service a(cloud)[云服务]
    service b(server)[服务器]
    service c(database)[数据库]
    service d(disk)[存储]
```

---

## 连接 Edge

### 基本连接

```mermaid
architecture-beta
    service a(server)[A]
    service b(database)[B]
    
    a:R -- L:b
```

### 连接方向

| 方向 | 说明 |
|------|------|
| `L` | 左侧 (Left) |
| `R` | 右侧 (Right) |
| `T` | 顶部 (Top) |
| `B` | 底部 (Bottom) |

### 连接语法

```text
服务A:方向 -- 方向:服务B
```

### 方向示例

```mermaid
architecture-beta
    service a(server)[A]
    service b(server)[B]
    service c(server)[C]
    service d(server)[D]
    
    a:R -- L:b
    a:B -- T:c
    b:B -- T:d
```

---

## 结点 Junction

### 使用结点

```mermaid
architecture-beta
    service a(server)[A]
    service b(server)[B]
    service c(server)[C]
    
    junction center
    
    a:R -- L:center
    b:L -- R:center
    center:B -- T:c
```

---

## 完整示例

### Web 应用架构

```mermaid
architecture-beta
    group api(cloud)[API 层]
    
    service client(internet)[客户端] 
    service lb(server)[负载均衡] in api
    service server1(server)[服务器1] in api
    service server2(server)[服务器2] in api
    service db(database)[数据库] in api
    
    client:R -- L:lb
    lb:R -- L:server1
    lb:R -- L:server2
    server1:B -- T:db
    server2:B -- T:db
```

### 微服务架构

```mermaid
architecture-beta
    group cloud(cloud)[云平台]
    
    group gateway_zone[网关区] in cloud
    service gateway(server)[API网关] in gateway_zone
    
    group service_zone[服务区] in cloud
    service user_svc(server)[用户服务] in service_zone
    service order_svc(server)[订单服务] in service_zone
    service product_svc(server)[商品服务] in service_zone
    
    group data_zone[数据区] in cloud
    service mysql(database)[MySQL] in data_zone
    service redis(database)[Redis] in data_zone
    
    service client(internet)[客户端]
    
    client:R -- L:gateway
    gateway:B -- T:user_svc
    gateway:B -- T:order_svc
    gateway:B -- T:product_svc
    user_svc:B -- T:mysql
    order_svc:B -- T:mysql
    order_svc:B -- T:redis
    product_svc:B -- T:mysql
    product_svc:B -- T:redis
```

### 三层架构

```mermaid
architecture-beta
    group presentation[表现层]
    service web(server)[Web服务器] in presentation
    service app(server)[App服务器] in presentation
    
    group business[业务层]
    service api1(server)[API服务1] in business
    service api2(server)[API服务2] in business
    
    group data[数据层]
    service db(database)[主数据库] in data
    service cache(database)[缓存] in data
    service storage(disk)[文件存储] in data
    
    service user(internet)[用户]
    
    user:B -- T:web
    user:B -- T:app
    web:B -- T:api1
    app:B -- T:api2
    api1:B -- T:db
    api1:B -- T:cache
    api2:B -- T:db
    api2:B -- T:storage
```

### 容器化部署

```mermaid
architecture-beta
    group k8s(cloud)[Kubernetes集群]
    
    group ingress_ns[Ingress命名空间] in k8s
    service ingress(server)[Ingress Controller] in ingress_ns
    
    group app_ns[应用命名空间] in k8s
    service deploy1(server)[Deployment-1] in app_ns
    service deploy2(server)[Deployment-2] in app_ns
    service deploy3(server)[Deployment-3] in app_ns
    
    group db_ns[数据命名空间] in k8s
    service mysql(database)[MySQL StatefulSet] in db_ns
    service redis(database)[Redis Cluster] in db_ns
    
    group storage_ns[存储] in k8s
    service pvc(disk)[PersistentVolume] in storage_ns
    
    service lb(server)[负载均衡]
    service user(internet)[用户]
    
    user:R -- L:lb
    lb:R -- L:ingress
    ingress:B -- T:deploy1
    ingress:B -- T:deploy2
    ingress:B -- T:deploy3
    deploy1:B -- T:mysql
    deploy2:B -- T:redis
    mysql:R -- L:pvc
```

---

## 常见错误

1. **使用 beta 版本关键字**:
   ```text
   ✅ architecture-beta
   ❌ architecture
   ```

2. **服务在分组内使用 `in`**:
   ```text
   ✅ service db(database)[DB] in cloud
   ❌ service db(database)[DB]
         in cloud
   ```

3. **连接方向格式**:
   ```text
   ✅ a:R -- L:b
   ❌ a -- b
   ❌ a:R -> L:b
   ```

4. **方向必须是大写字母**: L, R, T, B

5. **图标名小写**:
   ```text
   ✅ service a(server)[A]
   ❌ service a(Server)[A]
   ```

6. **分组必须先定义再引用**:
   ```text
   ✅ group cloud[云]
      service a[A] in cloud
   ```
