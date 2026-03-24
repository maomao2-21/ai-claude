# 飞书文档写入 Skill 使用示例

本文档提供详细的使用示例，帮助你快速上手。

## 示例 1: 简单文本文档

创建一个包含标题和段落的简单文档：

```bash
node skill.js --title "测试文档" --markdown "# 标题

这是第一段内容。

这是第二段内容。"
```

**输出**：
```json
{
  "success": true,
  "documentId": "doxcn1234567890",
  "documentUrl": "https://summerfarm.feishu.cn/docx/doxcn1234567890",
  "title": "测试文档"
}
```

---

## 示例 2: 技术排查文档

创建一个技术问题排查报告：

```bash
node skill.js --title "Redis连接超时排查报告" --markdown "# Redis连接超时问题排查报告

## 问题背景
- 时间: 2025-11-28 14:30
- 影响: 生产环境支付服务

## 问题现象
支付服务出现大量Redis连接超时错误：
\`\`\`
redis.clients.jedis.exceptions.JedisConnectionException: Could not get a resource from the pool
\`\`\`

## 排查过程

### 1. 检查Redis服务状态
\`\`\`bash
redis-cli ping
# 响应: PONG
\`\`\`
Redis服务正常。

### 2. 检查连接池配置
发现 \`maxTotal\` 设置为 8，在高并发下不足。

## 解决方案
调整Jedis连接池配置：
\`\`\`java
JedisPoolConfig config = new JedisPoolConfig();
config.setMaxTotal(100);
config.setMaxIdle(50);
config.setMinIdle(10);
\`\`\`

## 后续建议
- 添加连接池监控
- 设置合理的超时时间
- 考虑使用连接池预热"
```

---

## 示例 3: 技术方案文档

创建技术方案设计文档：

```bash
node skill.js --title "分布式锁实现方案" --markdown "# 分布式锁实现方案

## 背景和目标
在分布式系统中实现可靠的锁机制，防止并发操作冲突。

## 方案对比

### 方案1：基于Redis的分布式锁
优点：
- 性能高
- 实现简单

缺点：
- 需要处理锁超时问题
- 依赖Redis可用性

### 方案2：基于Zookeeper
优点：
- 可靠性高
- 自动释放锁

缺点：
- 性能相对较低
- 运维复杂

## 推荐方案
采用Redisson实现的分布式锁：

\`\`\`java
RLock lock = redisson.getLock(\"myLock\");
try {
    if (lock.tryLock(10, 30, TimeUnit.SECONDS)) {
        // 执行业务逻辑
    }
} finally {
    lock.unlock();
}
\`\`\`

## 风险和注意事项
- 需要合理设置锁超时时间
- 避免死锁情况
- 考虑锁降级方案"
```

---

## 示例 4: 会议纪要

创建会议纪要文档：

```bash
node skill.js --title "技术周会纪要（2025-11-28）" --markdown "# 技术周会纪要

**时间**: 2025-11-28 15:00-16:00
**参与者**: 张三、李四、王五

## 讨论要点

### 1. 微服务拆分进展
- 用户服务已拆分完成
- 订单服务拆分中，预计下周完成

### 2. 数据库性能优化
- 慢查询已优化 80%
- 剩余问题需要添加索引

### 3. 监控告警优化
- 新增 QPS 监控
- 调整告警阈值

## 关键决策
- 采用Consul作为服务注册中心
- 统一使用ELK进行日志收集

## 后续计划
- [ ] 完成订单服务拆分（李四，12/5前）
- [ ] 添加数据库索引（王五，12/1前）
- [ ] 部署Consul集群（张三，12/3前）"
```

---

## 示例 5: 使用文件内容

从本地Markdown文件创建文档：

```bash
# 先准备一个Markdown文件
cat > document.md <<EOF
# API 接口文档

## 用户登录
\`\`\`
POST /api/v1/login
\`\`\`

### 请求参数
- username: 用户名
- password: 密码

### 响应示例
\`\`\`json
{
  "code": 0,
  "data": {
    "token": "xxx",
    "userId": "123"
  }
}
\`\`\`
EOF

# 使用文件内容创建文档
node skill.js --title "API接口文档" --markdown "$(cat document.md)"
```

---

## 示例 6: 包含列表的文档

```bash
node skill.js --title "部署清单" --markdown "# 生产环境部署清单

## 部署前检查
- 代码已合并到master分支
- 单元测试全部通过
- 性能测试达标

## 部署步骤
1. 备份当前版本
2. 停止应用服务
3. 更新代码
4. 执行数据库迁移
5. 启动应用服务
6. 验证功能正常

## 回滚方案
如果部署失败：
1. 停止新版本服务
2. 恢复数据库备份
3. 启动旧版本服务
4. 通知相关人员

---

**负责人**: 运维团队
**预计时间**: 30分钟"
```

---

## 示例 7: 引用和代码混合

```bash
node skill.js --title "代码规范" --markdown "# 代码规范

## Java命名规范

> 良好的命名是代码可读性的基础。

### 类名
类名使用 \`UpperCamelCase\` 风格：
\`\`\`java
public class UserService {
    // ...
}
\`\`\`

### 方法名
方法名使用 \`lowerCamelCase\` 风格：
\`\`\`java
public void getUserById(Long id) {
    // ...
}
\`\`\`

### 常量
常量使用全大写，单词间用下划线分隔：
\`\`\`java
public static final int MAX_RETRY_TIMES = 3;
\`\`\`

> 注意：遵守规范能让团队协作更加顺畅。"
```

---

## 示例 8: 在 Claude Code 中使用

在 Claude Code 对话中：

```
User: 我们刚才讨论了数据库索引优化的问题，帮我生成一个飞书文档总结一下。

Claude: 好的，我来帮你创建一个数据库索引优化的文档。

<Claude生成Markdown内容>

<Claude执行>
node ~/.claude/skills/write_to_feishu_doc/skill.js \
  --title "数据库索引优化讨论总结" \
  --markdown "$(cat /tmp/doc_content.md)"

✅ 文档创建成功！

📄 标题: 数据库索引优化讨论总结
🔗 链接: https://summerfarm.feishu.cn/docx/doxcn9876543210
📁 位置: 个人空间
```

---

## 示例 9: 错误处理示例

**说明**：现已内置公共凭证，一般不会出现"缺少环境变量"的错误。如果您遇到"权限不足"或"网络错误"，请检查飞书后台配置或网络连接。

---

## 示例 10: 使用包装脚本

首次运行会自动安装依赖：

```bash
cd ~/.claude/skills/write_to_feishu_doc

# 首次运行
./run.sh --title "测试文档" --markdown "# 测试内容"

# 输出:
📦 首次运行，正在安装依赖...

added 5 packages in 2s
✅ 依赖安装完成
🔑 正在获取访问令牌...
📄 正在创建文档: 测试文档
✏️  正在写入内容...
✅ 文档创建成功！
{
  "success": true,
  "documentId": "doxcn...",
  "documentUrl": "https://summerfarm.feishu.cn/docx/...",
  "title": "测试文档"
}

# 后续运行无需安装依赖，直接执行
./run.sh --title "第二个文档" --markdown "# 内容"
```

---

## 技巧和最佳实践

### 1. 使用Heredoc简化多行输入

```bash
node skill.js --title "文档标题" --markdown "$(cat <<'EOF'
# 主标题

## 章节1
内容...

## 章节2
内容...
EOF
)"
```

### 2. 文档标题命名建议

- 包含日期：`技术周会纪要（2025-11-28）`
- 包含版本：`API文档 v2.0`
- 包含状态：`支付系统重构方案（草稿）`

### 3. 内容组织建议

- 使用清晰的标题层级
- 重要内容使用引用块突出
- 代码示例包含必要注释
- 列表保持条目简洁

### 4. 错误处理

总是检查返回的JSON结果：

```bash
result=$(node skill.js --title "..." --markdown "...")
if echo "$result" | jq -e '.success' > /dev/null; then
  url=$(echo "$result" | jq -r '.documentUrl')
  echo "文档创建成功: $url"
else
  error=$(echo "$result" | jq -r '.error')
  echo "创建失败: $error"
fi
```

---

**更多示例和用法，请参考 README.md 和 SKILL.md。**
