# Java 代码审查工具 - MR版 (cr-java-mr)

## 概述

`cr-java-mr` 是专为云效流水线设计的 Java 代码审查 Skill。对云效合并请求(MR)进行代码审查，将结果直接发表为MR评论。

## 快速开始

### 1. 配置环境变量

```bash
export YUNXIAO_TOKEN="pt-xxx"
```

### 2. 在 Claude Code 中使用

```
使用 cr-java-mr 审查 https://codeup.aliyun.com/xxx/change/123
```

## 文件结构

```
cr-java-mr/
├── SKILL.md                    # 技能定义
├── README.md                   # 使用文档
└── scripts/
    ├── check_env.sh            # 环境检查
    ├── get_mr_changes.sh       # 获取MR变更
    └── post_comment.sh         # 发表评论
```

## 评审标准

共享使用 [cr-java/REVIEW_STANDARDS.md](../cr-java/REVIEW_STANDARDS.md)

## 与 cr-java 的对比

| 特性 | cr-java | cr-java-mr |
|------|---------|------------|
| 输入 | 本地Git分支 | 云效MR链接 |
| 获取diff | `git diff` | 云效API |
| 输出 | 飞书文档 | MR评论 |
| 使用场景 | 本地开发 | 流水线自动化 |

## 环境变量

| 变量名 | 必需 | 说明 |
|-------|-----|------|
| `YUNXIAO_TOKEN` | ✅ | 云效个人访问令牌 |

## 依赖

- `curl`
- `jq`

---

**版本**: 1.0.0  
**最后更新**: 2025-12-14
