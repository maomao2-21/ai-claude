---
name: restart
description: 启动本Spring Boot应用。当用户说"启动应用"、"restart"、"重启项目"、"运行项目"时触发此Skill。
---

# Spring Boot 应用启动技能 (restart)

## 快速使用

直接调用脚本启动应用：

```bash
bash .claude/skills/restart/restart.sh [options]
```

## 参数说明

| 短参数 | 长参数         | 默认值   | 说明                |
| ------ | -------------- | -------- | ------------------- |
| `-p`   | `--profile`    | `dev`    | Spring 配置环境     |
| `-P`   | `--port`       | `8080`   | 应用端口            |
| `-g`   | `--group`      | `local`  | Dubbo provider 分组 |
| `-d`   | `--debug`      | `5050`   | 远程调试端口        |
| `-j`   | `--jar`        | 自动发现 | JAR 文件路径        |
| `-m`   | `--memory`     | `1024m`  | 最大堆内存          |
| `-k`   | `--kill-only`  | -        | 仅终止进程          |
| `-f`   | `--foreground` | -        | 前台运行            |
| `-h`   | `--help`       | -        | 显示帮助            |

## 使用示例

### 默认启动

```bash
bash .claude/skills/restart/restart.sh
```

### 自定义环境和端口

```bash
bash .claude/skills/restart/restart.sh -p qa -P 9090
```

### 自定义 Dubbo 分组

```bash
bash .claude/skills/restart/restart.sh -g mygroup
```

### 仅终止进程

```bash
bash .claude/skills/restart/restart.sh -k
```

### 前台运行（调试用）

```bash
bash .claude/skills/restart/restart.sh -f
```

## 功能特性

1. **智能 JAR 发现**：自动在 `./target/` 和 `./starter/target/` 中查找 JAR 文件
2. **自动端口清理**：启动前自动终止占用目标端口的进程
3. **远程调试支持**：默认开启调试端口，可直接连接 IDE 进行调试
4. **彩色输出**：清晰的状态日志

## 前置条件

- JAR 文件必须存在，如不存在请先运行：`mvn clean package -DskipTests`
- JDK 版本：8.0.432-zulu
