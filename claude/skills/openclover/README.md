# OpenClover 代码覆盖率工具

封装 OpenClover Maven 插件的使用，简化覆盖率测试流程。

## 快速开始

```bash
# 运行覆盖率测试（自动配置 OpenClover）
bash ~/.claude/skills/openclover/run.sh run UserServiceMockTest

# 查看覆盖率摘要
bash ~/.claude/skills/openclover/run.sh summary

# 打开 HTML 报告
bash ~/.claude/skills/openclover/run.sh open
```

> **自动配置**: `run` 命令会自动检测并配置 OpenClover，无需手动执行 `setup`

## 子命令

| 命令 | 说明 |
|------|------|
| `setup` | 检查并自动配置 POM 中的 OpenClover 插件 |
| `run <TestClass>` | 运行覆盖率测试（自动配置 OpenClover） |
| `summary` | 输出 JSON 格式覆盖率摘要 |
| `open` | 打开 HTML 覆盖率报告 |

## 参数

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `-p, --profile` | Spring 配置环境 | dev |
| `-a, --aggregate` | 强制生成聚合报告 | 自动检测 |
| `-t, --target` | 过滤特定类的覆盖率 | - |

> **多模块项目**: 自动检测并启用聚合报告，无需手动指定 `-a` 参数

## 覆盖率目标

- 行覆盖率: >= 80%
- 分支覆盖率: >= 70%
- 方法覆盖率: >= 90%

## 注意事项

1. 只使用 `*MockTest` 类进行覆盖率测试
2. 脚本已内置 Dubbo 优化配置
3. **自动配置**: 脚本会智能检测 POM 结构并自动添加 OpenClover 配置
   - 多模块项目：添加到 `<pluginManagement>` 或 `<build><plugins>`
   - 单模块项目：添加到 `<build><plugins>` 或自动创建 build 结构
4. **聚合报告**: 多模块项目自动启用聚合模式
