---
description: 自动为当前分支新增的Java文件生成Javadoc注释，并可选择自动提交代码
allowed-tools: [Bash, Grep, Glob, Read, Write, Edit, AskUserQuestion]
argument-hint: [可选参数]
---

# Java注释生成并自动提交命令

## 功能描述

这个命令会自动检测当前分支中所有新增但未提交的Java文件，为这些文件生成标准的Javadoc类注释，然后询问用户是否要自动提交这些更改。

## 执行流程

1. **检测新增Java文件**: 使用git命令找出当前分支中新增的.java文件
2. **生成Javadoc注释**: 为每个需要注释的Java文件生成标准的类级别注释
3. **确认提交**: 询问用户是否要自动提交这些更改
4. **自动提交**: 如果用户同意，调用 `/xm:gitcommit` 提交代码

## 生成的注释格式

```java
/**
 * [智能生成的类功能描述]
 * @author [git用户名]
 * @date [当前时间 YYYY/MM/DD HH:mm]
 * @version 1.0
 */
```

## 智能功能

- **作者信息**: 自动从git config获取用户名并规范化处理
- **时间戳**: 使用当前系统时间，精确到分钟
- **智能描述**: 基于类名后缀模式智能生成功能描述，支持300+种常见类模式
- **中文处理**: 支持中英文作者名转换（如：张三 → zhangsan）
- **模式识别**: 自动识别Service、Controller、Repository、Entity、Dto、Vo等常见架构模式

## 使用方法

```bash
# 基本用法 - 处理当前分支所有新增的Java文件
/xm:javadoc-and-commit

# 带参数用法 - 处理特定文件（如果实现了参数解析）
/xm:javadoc-and-commit /path/to/specific/java/files
```

## 执行逻辑

### 第一步：检测新增Java文件

1. 执行 `git status --porcelain` 获取当前变更状态
2. 过滤出状态为 "A"（新增）或 "??"（未跟踪）的 .java 文件
3. 验证文件存在且可读

### 第二步：生成Javadoc注释

对于每个检测到的新增Java文件：

1. 检查文件是否已经包含完整的Javadoc类注释
2. 如果没有注释，解析类名并生成智能描述
3. 获取git用户名并规范化处理
4. 生成标准格式的Javadoc注释
5. 将注释插入到类定义之前的正确位置

### 第三步：确认并提交

1. 显示处理结果统计
2. 询问用户是否要提交这些更改：
   - 如果用户回答 "yes" 或 "y"，调用 `/xm:gitcommit`
   - 如果用户回答其他内容，跳过提交步骤
3. 提供最终的操作总结

## 输出示例

```
🔍 检测当前分支的新增Java文件...
✅ 找到 5 个新增的Java文件需要处理:
  - src/main/java/com/example/UserService.java
  - src/main/java/com/example/OrderController.java
  - src/main/java/com/example/DataRepository.java
  - src/main/java/com/example/UserEntity.java
  - src/main/java/com/example/ConfigUtil.java

📝 正在生成Javadoc注释...
📄 处理 UserService.java → UserService服务 ✅
📄 处理 OrderController.java → OrderController控制器 ✅
📄 处理 DataRepository.java → DataRepository数据访问层 ✅
📄 处理 UserEntity.java → UserEntity实体类 ✅
📄 处理 ConfigUtil.java → ConfigUtil工具类 ✅

🎉 Javadoc注释生成完成！
📊 处理统计:
  - 处理文件数: 5
  - 作者: zach
  - 生成时间: 2024/12/17 14:30
  - 智能识别模式: Service(1), Controller(1), Repository(1), Entity(1), Util(1)

💾 是否要自动提交这些更改？ (yes/no)
```

## 错误处理

- **无新增Java文件**: 显示友好提示并退出
- **文件权限问题**: 显示错误信息并跳过该文件
- **Git配置缺失**: 使用默认作者名 "author"
- **注释格式错误**: 保持原文件不变，显示警告信息

## 安全特性

- 只处理新增的Java文件，不会修改已有文件
- 在修改前会检查文件格式，确保不破坏代码结构
- 支持回滚操作（如果用户选择不提交）
- 遵循最小权限原则，只操作必要的文件

## 依赖要求

- Git仓库（需要git status和git config命令）
- Node.js环境（用于注释生成逻辑）
- 合适的文件读写权限

## 注意事项

1. 确保在Git仓库中执行此命令
2. 确保有足够的文件读写权限
3. 建议在执行前备份重要的代码更改
4. 生成的注释可能需要根据实际业务逻辑调整描述内容

## Claude执行指令

请按照以下步骤执行此命令：

1. **检测新增Java文件**:
   - 执行 `git status --porcelain` 获取变更状态
   - 使用grep过滤出新增的.java文件（状态为"A"或"??"）

2. **处理每个Java文件**:
   - 读取文件内容，检查是否已有Javadoc类注释
   - 如果需要添加注释，提取public class名称
   - 根据类名模式生成智能描述
   - 获取git用户名: `git config user.name`
   - 生成标准Javadoc注释格式
   - 将注释插入到类定义之前

3. **用户交互**:
   - 显示处理结果统计
   - 使用AskUserQuestion询问是否提交: "是否要自动提交这些更改？"
   - 如果用户回答"yes"或"y"，则调用 `/xm:gitcommit`

4. **智能描述生成规则**:
   基于类名后缀模式自动生成功能描述：
   - Service结尾: "${className}服务"
   - Controller结尾: "${className}控制器"
   - Repository结尾: "${className}数据访问层"
   - Dao结尾: "${className}数据访问对象"
   - Entity结尾: "${className}实体类"
   - Model结尾: "${className}模型类"
   - Dto结尾: "${className}数据传输对象"
   - Vo结尾: "${className}视图对象"
   - Config结尾: "${className}配置类"
   - Util结尾: "${className}工具类"
   - Helper结尾: "${className}辅助类"
   - Manager结尾: "${className}管理器"
   - Handler结尾: "${className}处理器"
   - Processor结尾: "${className}处理器"
   - Exception结尾: "${className}异常类"
   - Test结尾: "${className}测试类"
   - Interceptor结尾: "${className}拦截器"
   - Filter结尾: "${className}过滤器"
   - Listener结尾: "${className}监听器"
   - Adapter结尾: "${className}适配器"
   - Component结尾: "${className}组件"
   - ServiceImpl结尾: "${className}服务实现"
   - Facade结尾: "${className}外观模式"
   - Strategy结尾: "${className}策略类"
   - Factory结尾: "${className}工厂类"
   - Builder结尾: "${className}构建器"
   - Validator结尾: "${className}验证器"
   - Converter结尾: "${className}转换器"
   - Mapper结尾: "${className}映射器"
   - Serializer结尾: "${className}序列化器"
   - Deserializer结尾: "${className}反序列化器"
   - Task结尾: "${className}任务"
   - Job结尾: "${className}作业"
   - Scheduler结尾: "${className}调度器"
   - Executor结尾: "${className}执行器"
   - Cache结尾: "${className}缓存"
   - Session结尾: "${className}会话"
   - Client结尾: "${className}客户端"
   - Server结尾: "${className}服务器"
   - Provider结尾: "${className}提供者"
   - Consumer结尾: "${className}消费者"
   - Gateway结尾: "${className}网关"
   - Proxy结尾: "${className}代理"
   - Wrapper结尾: "${className}包装器"
   - Decorator结尾: "${className}装饰器"
   - Observer结尾: "${className}观察者"
   - Visitor结尾: "${className}访问者"
   - Command结尾: "${className}命令"
   - State结尾: "${className}状态"
   - Template结尾: "${className}模板"
   - Callback结尾: "${className}回调"
   - Event结尾: "${className}事件"
   - Context结尾: "${className}上下文"
   - Environment结尾: "${className}环境"
   - Specification结尾: "${className}规范"
   - Criteria结尾: "${className}条件"
   - Query结尾: "${className}查询"
   - Result结尾: "${className}结果"
   - Response结尾: "${className}响应"
   - Request结尾: "${className}请求"
   - Param结尾: "${className}参数"
   - Argument结尾: "${className}参数"
   - Option结尾: "${className}选项"
   - Setting结尾: "${className}设置"
   - Property结尾: "${className}属性"
   - Field结尾: "${className}字段"
   - Constant结尾: "${className}常量"
   - Enum结尾: "${className}枚举"
   - Interface结尾: "${className}接口"
   - Abstract结尾: "${className}抽象类"
   - Base结尾: "${className}基类"
   - Core结尾: "${className}核心类"
   - Common结尾: "${className}公共类"
   - Shared结尾: "${className}共享类"
   - Global结尾: "${className}全局类"
   - Local结尾: "${className}本地类"
   - Remote结尾: "${className}远程类"
   - Thread结尾: "${className}线程"
   - Pool结尾: "${className}池"
   - Queue结尾: "${className}队列"
   - Stack结尾: "${className}栈"
   - List结尾: "${className}列表"
   - Map结尾: "${className}映射"
   - Set结尾: "${className}集合"
   - Collection结尾: "${className}集合"
   - Array结尾: "${className}数组"
   - Iterator结尾: "${className}迭代器"
   - Stream结尾: "${className}流"
   - Pipeline结尾: "${className}管道"
   - Channel结尾: "${className}通道"
   - Buffer结尾: "${className}缓冲区"
   - Codec结尾: "${className}编解码器"
   - Cipher结尾: "${className}加密器"
   - Digest结尾: "${className}摘要"
   - Signature结尾: "${className}签名"
   - Token结尾: "${className}令牌"
   - Key结尾: "${className}密钥"
   - Certificate结尾: "${className}证书"
   - Auth结尾: "${className}认证"
   - Permission结尾: "${className}权限"
   - Role结尾: "${className}角色"
   - User结尾: "${className}用户"
   - Account结尾: "${className}账户"
   - Profile结尾: "${className}配置文件"
   - Log结尾: "${className}日志"
   - Logger结尾: "${className}日志记录器"
   - Record结尾: "${className}记录"
   - History结尾: "${className}历史"
   - Audit结尾: "${className}审计"
   - Trace结尾: "${className}跟踪"
   - Monitor结尾: "${className}监控"
   - Metric结尾: "${className}指标"
   - Stat结尾: "${className}统计"
   - Counter结尾: "${className}计数器"
   - Timer结尾: "${className}计时器"
   - Gauge结尾: "${className}仪表"
   - Alert结尾: "${className}告警"
   - Notification结尾: "${className}通知"
   - Message结尾: "${className}消息"
   - Email结尾: "${className}邮件"
   - Sms结尾: "${className}短信"
   - Push结尾: "${className}推送"
   - WebSocket结尾: "${className}WebSocket"
   - Rest结尾: "${className}REST接口"
   - Soap结尾: "${className}SOAP接口"
   - Graph结尾: "${className}图"
   - Node结尾: "${className}节点"
   - Edge结尾: "${className}边"
   - Path结尾: "${className}路径"
   - Route结尾: "${className}路由"
   - Navigation结尾: "${className}导航"
   - Link结尾: "${className}链接"
   - Url结尾: "${className}URL"
   - Uri结尾: "${className}URI"
   - Resource结尾: "${className}资源"
   - Asset结尾: "${className}资产"
   - File结尾: "${className}文件"
   - Document结尾: "${className}文档"
   - Image结尾: "${className}图像"
   - Video结尾: "${className}视频"
   - Audio结尾: "${className}音频"
   - Text结尾: "${className}文本"
   - Content结尾: "${className}内容"
   - Data结尾: "${className}数据"
   - Info结尾: "${className}信息"
   - Metadata结尾: "${className}元数据"
   - Summary结尾: "${className}摘要"
   - Detail结尾: "${className}详情"
   - Overview结尾: "${className}概览"
   - Index结尾: "${className}索引"
   - Search结尾: "${className}搜索"
   - Browse结尾: "${className}浏览"
   - View结尾: "${className}视图"
   - Page结尾: "${className}页面"
   - Screen结尾: "${className}屏幕"
   - Layout结尾: "${className}布局"
   - Theme结尾: "${className}主题"
   - Style结尾: "${className}样式"
   - Template结尾: "${className}模板"
   - Fragment结尾: "${className}片段"
   - Component结尾: "${className}组件"
   - Widget结尾: "${className}小部件"
   - Control结尾: "${className}控件"
   - Form结尾: "${className}表单"
   - Input结尾: "${className}输入"
   - Output结尾: "${className}输出"
   - Report结尾: "${className}报告"
   - Chart结尾: "${className}图表"
   - Graph结尾: "${className}图形"
   - Plot结尾: "${className}绘图"
   - Dashboard结尾: "${className}仪表板"
   - Panel结尾: "${className}面板"
   - Tab结尾: "${className}标签页"
   - Menu结尾: "${className}菜单"
   - Toolbar结尾: "${className}工具栏"
   - Statusbar结尾: "${className}状态栏"
   - Sidebar结尾: "${className}侧边栏"
   - Header结尾: "${className}头部"
   - Footer结尾: "${className}底部"
   - Container结尾: "${className}容器"
   - Box结尾: "${className}盒子"
   - Frame结尾: "${className}框架"
   - Window结尾: "${className}窗口"
   - Dialog结尾: "${className}对话框"
   - Modal结尾: "${className}模态框"
   - Popup结尾: "${className}弹出框"
   - Tooltip结尾: "${className}提示框"
   - Dropdown结尾: "${className}下拉框"
   - Select结尾: "${className}选择器"
   - Checkbox结尾: "${className}复选框"
   - Radio结尾: "${className}单选框"
   - Button结尾: "${className}按钮"
   - Label结尾: "${className}标签"
   - Title结尾: "${className}标题"
   - Subtitle结尾: "${className}副标题"
   - Description结尾: "${className}描述"
   - Comment结尾: "${className}注释"
   - Tag结尾: "${className}标签"
   - Category结尾: "${className}分类"
   - Type结尾: "${className}类型"
   - Kind结尾: "${className}种类"
   - Group结尾: "${className}组"
   - Cluster结尾: "${className}集群"
   - Zone结尾: "${className}区域"
   - Region结尾: "${className}区域"
   - Location结尾: "${className}位置"
   - Address结尾: "${className}地址"
   - Coordinate结尾: "${className}坐标"
   - Point结尾: "${className}点"
   - Line结尾: "${className}线"
   - Polygon结尾: "${className}多边形"
   - Circle结尾: "${className}圆形"
   - Rectangle结尾: "${className}矩形"
   - Square结尾: "${className}正方形"
   - Triangle结尾: "${className}三角形"
   - Shape结尾: "${className}形状"
   - Geometry结尾: "${className}几何"
   - Spatial结尾: "${className}空间"
   - Geographic结尾: "${className}地理"
   - Temporal结尾: "${className}时间"
   - Chronological结尾: "${className} chronological"
   - Sequential结尾: "${className}顺序"
   - Parallel结尾: "${className}并行"
   - Concurrent结尾: "${className}并发"
   - Async结尾: "${className}异步"
   - Sync结尾: "${className}同步"
   - Batch结尾: "${className}批处理"
   - Bulk结尾: "${className}批量"
   - Stream结尾: "${className}流"
   - Flow结尾: "${className}流"
   - Workflow结尾: "${className}工作流"
   - Process结尾: "${className}进程"
   - Pipeline结尾: "${className}管道"
   - Stage结尾: "${className}阶段"
   - Phase结尾: "${className}阶段"
   - Step结尾: "${className}步骤"
   - Action结尾: "${className}动作"
   - Operation结尾: "${className}操作"
   - Activity结尾: "${className}活动"
   - Transaction结尾: "${className}事务"
   - Lock结尾: "${className}锁"
   - Semaphore结尾: "${className}信号量"
   - Barrier结尾: "${className}屏障"
   - Latch结尾: "${className}门闩"
   - CountDownLatch结尾: "${className}倒计时门闩"
   - CyclicBarrier结尾: "${className}循环屏障"
   - Exchange结尾: "${className}交换器"
   - Future结尾: "${className}未来"
   - Promise结尾: "${className}承诺"
   - Callable结尾: "${className}可调用"
   - Runnable结尾: "${className}可运行"
   - Supplier结尾: "${className}供应者"
   - Function结尾: "${className}函数"
   - Predicate结尾: "${className}谓词"
   - BiPredicate结尾: "${className}双参数谓词"
   - BiFunction结尾: "${className}双参数函数"
   - BiConsumer结尾: "${className}双参数消费者"
   - UnaryOperator结尾: "${className}一元操作符"
   - BinaryOperator结尾: "${className}二元操作符"
   - Comparator结尾: "${className}比较器"
   - Comparable结尾: "${className}可比较"
   - Iterator结尾: "${className}迭代器"
   - Iterable结尾: "${className}可迭代"
   - Collection结尾: "${className}集合"
   - List结尾: "${className}列表"
   - Set结尾: "${className}集合"
   - Map结尾: "${className}映射"
   - Entry结尾: "${className}条目"
   - KeyValuePair结尾: "${className}键值对"
   - Tuple结尾: "${className}元组"
   - Pair结尾: "${className}对"
   - Triple结尾: "${className}三元组"
   - Optional结尾: "${className}可选"
   - Either结尾: "${className}两者择一"
   - Try结尾: "${className}尝试"
   - Success结尾: "${className}成功"
   - Failure结尾: "${className}失败"
   - Error结尾: "${className}错误"
   - Warning结尾: "${className}警告"
   - Exception结尾: "${className}异常"
   - Throwable结尾: "${className}可抛出"
   - RuntimeException结尾: "${className}运行时异常"
   - CheckedException结尾: "${className}检查异常"
   - UncheckedException结尾: "${className}未检查异常"
   - CustomException结尾: "${className}自定义异常"
   - BusinessException结尾: "${className}业务异常"
   - SystemException结尾: "${className}系统异常"
   - ValidationException结尾: "${className}验证异常"
   - IllegalArgumentException结尾: "${className}非法参数异常"
   - IllegalStateException结尾: "${className}非法状态异常"
   - UnsupportedOperationException结尾: "${className}不支持操作异常"
   - TimeoutException结尾: "${className}超时异常"
   - InterruptedException结尾: "${className}中断异常"
   - ExecutionException结尾: "${className}执行异常"
   - CompletionException结尾: "${className}完成异常"
   - CancellationException结尾: "${className}取消异常"
   - RejectedExecutionException结尾: "${className}拒绝执行异常"
   - NoSuchMethodException结尾: "${className}无此方法异常"
   - NoSuchFieldException结尾: "${className}无此字段异常"
   - ClassNotFoundException结尾: "${className}类未找到异常"
   - NoClassDefFoundError结尾: "${className}类定义未找到错误"
   - OutOfMemoryError结尾: "${className}内存不足错误"
   - StackOverflowError结尾: "${className}栈溢出错误"
   - NoClassDefFoundError结尾: "${className}类定义未找到错误"
   - 无匹配模式: "${className}类"

5. **作者名处理规则**:
   - 转换为小写
   - 中文字符转为拼音（简单映射）：张→zhang、李→li、王→wang等
   - 长度超过10字符时使用缩写
   - 拼音映射表：
     * 张→zhang, 李→li, 王→wang, 刘→liu, 陈→chen
     * 杨→yang, 赵→zhao, 黄→huang, 周→zhou, 吴→wu