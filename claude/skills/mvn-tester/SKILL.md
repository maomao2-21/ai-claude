---
name: mvn-tester
description: 运行Maven单元测试或集成测试。当用户说"运行测试"、"mvn test"、"执行单元测试"、"跑测试"时触发此Skill。
---

# Maven 测试技能 (mvn-tester) - 简化版

## 功能说明

- **自动检测 starter 模块**：通过查找 `*Application.java` Spring Boot 启动类位置自动判断
- **统一执行方式**：无论是单元测试还是集成测试，都使用相同的命令格式
- **简洁的参数**：只保留最常用的 profile 和 dubbo group 配置

## 使用方法

```bash
bash ~/.claude/skills/mvn-tester/mvn-tester.sh [options] <test-class>
```

## 参数说明

| 短参数 | 长参数      | 默认值       | 说明                 |
| ------ | ----------- | ------------ | -------------------- |
| `-p`   | `--profile` | `dev2`       | Spring 配置环境      |
| `-g`   | `--group`   | `local-test` | Dubbo provider group |
| `-h`   | `--help`    | -            | 显示帮助             |

## 使用示例

```bash
# 基本用法 - 运行测试类
bash ~/.claude/skills/mvn-tester/mvn-tester.sh OrderServiceTest

# 运行集成测试（完全相同的方式）
bash ~/.claude/skills/mvn-tester/mvn-tester.sh OrderStatusMonitorTaskIntegrationTest

# 指定环境
bash ~/.claude/skills/mvn-tester/mvn-tester.sh -p dev3 OrderServiceTest

# 指定 dubbo group
bash ~/.claude/skills/mvn-tester/mvn-tester.sh -g my-group OrderServiceTest

# 完整示例
bash ~/.claude/skills/mvn-tester/mvn-tester.sh -p qa -g test-group MyServiceIntegrationTest
```

## 实际执行的命令

脚本会自动生成类似以下的 Maven 命令：

```bash
# 如果检测到 starter 模块
mvn -pl starter test -Dtest=OrderStatusMonitorTaskIntegrationTest -Dspring.profiles.active=dev2 -DargLine="-Ddubbo.provider.group=local-test"

# 如果没有 starter 模块
mvn test -Dtest=OrderServiceTest -Dspring.profiles.active=dev2 -DargLine="-Ddubbo.provider.group=local-test"
```

## 工作原理

1. **查找项目根目录**：向上遍历查找包含 `pom.xml` 的最顶层目录
2. **检测 starter 模块**：在项目中查找 `*Application.java` 文件，判断其所在模块
3. **构建并执行命令**：根据配置生成 Maven 命令并执行

## 注意事项

- 需要在 Maven 项目目录下运行
- 脚本会自动 `cd` 到项目根目录执行
- 如果没有找到 starter 模块，将在项目根目录执行测试
