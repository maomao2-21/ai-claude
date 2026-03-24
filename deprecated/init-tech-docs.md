---
description: "读取技术方案文档，创建分支、生成TODO清单并保存为项目文档"
allowed-tools: ["Bash", "Read", "TodoWrite", "Write"]
argument-hint: "飞书文档链接（推荐）或者本地文件路径"
---

# 技术方案初始化命令

这个命令会读取技术方案文档（支持飞书文档链接或本地PDF/Markdown），自动创建规范的git分支，生成开发TODO清单，并将技术方案内容保存为项目文档（类似CLAUDE.md），作为该需求的开发指引文件。

## 使用方法

```bash
/xm:init-tech-docs <飞书文档链接>
```

**参数说明**：
- `<飞书文档链接>`：必填参数，技术方案文档的飞书链接或本地文件路径
  - **推荐方式 - 飞书文档链接**：支持 wiki/doc/docx 格式
    - 示例：`/xm:init-tech-docs https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld`
  - **备选方式 - 本地文件路径**：支持 `.pdf`、`.md` 格式
    - 示例：`/xm:init-tech-docs /Users/username/Documents/技术方案.md`

## 工作流程

### 步骤一：参数解析与文件读取

1. **打印步骤日志**：
   ```
   📖 开始读取技术方案文档...
   ```

2. **解析用户指令并检测参数类型**：
   - 提取第一个参数作为 `<飞书文档链接或本地文件路径>`
   - 如果用户未提供参数，立即终止并提示：
     ```
     ❌ 错误：缺少必填参数

     使用方法：
     /xm:init-tech-docs <飞书文档链接>

     推荐方式（飞书链接）：
     /xm:init-tech-docs https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld

     备选方式（本地文件）：
     /xm:init-tech-docs /Users/username/Documents/技术方案.md
     ```

   - **检测参数类型**：
     - 如果参数以 `http://` 或 `https://` 开头，且包含 `feishu.cn`，判定为**飞书链接**
     - 否则判定为**本地文件路径**

3. **处理飞书文档链接**（如果是飞书链接）：

   a. **调用飞书文档获取 skill**：
   - 使用 Bash 工具执行以下命令：
     ```bash
     node ~/.claude/skills/feishu-doc-read/skill.js --no-save "<飞书链接>"
     ```
   - 捕获标准输出（stdout）作为 markdown 内容
   - 如果执行失败（退出码非0），提示用户并终止：
     ```
     ❌ 错误：无法获取飞书文档内容

     可能的原因：
     1. 飞书链接格式不正确
     2. 应用权限不足
     3. 网络连接问题
     4. 文档不存在或无访问权限

     请检查后重试。
     ```

   b. **打印确认信息**：
   ```
   ✅ 飞书文档获取成功
   - 文档链接：<飞书链接>
   - 文档格式：Markdown（已转换）

   📊 开始解析技术方案...
   ```

4. **处理本地文件路径**（如果是本地路径）：

   a. **验证文件格式**：
   - 检查文件扩展名是否为 `.pdf` 或 `.md`
   - 如果格式不支持，提示：
     ```
     ❌ 错误：不支持的文件格式

     当前仅支持以下格式：
     - PDF文件 (.pdf)
     - Markdown文件 (.md)

     您提供的文件：<文件路径>

     💡 提示：推荐使用飞书文档链接，无需手动下载文件。
     ```

   b. **读取文件内容**：
   - 使用 `Read` 工具读取文件内容
   - 如果文件不存在或读取失败，提示：
     ```
     ❌ 错误：无法读取文件

     请检查：
     1. 文件路径是否正确
     2. 文件是否存在
     3. 文件是否有读取权限

     文件路径：<文件路径>

     💡 提示：推荐使用飞书文档链接，无需手动下载文件。
     ```

   c. **打印确认信息**：
   ```
   ✅ 文件读取成功
   - 文件路径：<文件路径>
   - 文件格式：PDF/Markdown

   📊 开始解析技术方案...
   ```

### 步骤二：提取技术方案核心信息

从技术方案文档中提取以下关键信息：

1. **方案名称/功能名称**：用于生成分支描述
2. **核心模块/组件**：识别需要开发的主要模块
3. **实施步骤**：识别技术方案中列出的开发步骤或实现计划
4. **技术栈/依赖**：需要引入的技术组件或第三方库
5. **数据模型变更**：涉及的数据库表、字段修改

**解析规则**：
- 优先识别带编号的实施步骤（如：1. 2. 3. 或一、二、三）
- 识别标题中包含"步骤"、"阶段"、"实施"、"开发计划"等关键词的章节
- 识别Checklist或TODO清单格式（- [ ] 或 ☐）
- 识别分层架构描述（Controller -> Service -> Repository等）

### 步骤三：创建Git分支

1. **创建分支**：
使用 `/xm:create-branch` 命令，完成git分支的创建，并切换到新分支

2. **输出分支创建信息**：
   ```
   ✅ 分支创建成功
   - 分支类型：feature
   - 开发者：zhangsan
   - 分支名称：feature/zhangsan/payment-channel-management
   - 基于分支：master (最新)
   ```

### 步骤四：生成开发TODO清单

使用 `TodoWrite` 工具创建开发任务清单：

1. **任务优先级排序**：
   - P0：基础设施/依赖引入（如果需要）
   - P1：核心功能模块开发
   - P2：测试和文档

2. **任务粒度控制**：
   - 每个TODO应该是可独立完成的小任务
   - 避免过于宽泛的任务描述
   - 尽量拆分为单个文件或单个功能点

3. **TODO格式规范**：
   - `content`：使用祈使句，明确描述要做的事（如"实现支付渠道配置Service"）
   - `activeForm`：使用现在进行时（如"实现支付渠道配置Service中"）
   - `status`：全部初始化为 `pending`

4. **常见任务类型模板**：
   - 数据库相关：`执行DDL建表脚本` / `创建xxx数据表`
   - 实体类：`创建xxx Entity` / `定义xxx数据模型`
   - Repository层：`实现xxx Repository接口`
   - Service层：`实现xxx Service业务逻辑`
   - Controller层：`实现xxx Controller接口`
   - 配置类：`配置xxx功能模块` / `添加xxx配置项`
   - 测试相关：`编写xxx单元测试` / `编写xxx集成测试`
   - 文档相关：`更新API文档` / `编写使用说明`

5. **输出TODO清单预览**：
   ```
   📋 已生成开发TODO清单（共X项任务）

   待完成任务：
   1. 执行支付渠道表DDL脚本
   2. 创建PaymentChannel Entity
   3. 实现PaymentChannelRepository接口
   4. 实现PaymentChannelService业务逻辑
   5. 实现PaymentChannelController接口
   6. 编写支付渠道相关单元测试
   7. 更新API接口文档
   ```

### 步骤五：生成并保存项目文档

使用 `Write` 工具将技术方案内容保存为项目文档文件：

1. **确定文档文件名**：
   - 文件名格式：`FEATURE_<功能名称>.md`
   - 功能名称使用大写字母和下划线（UPPER_SNAKE_CASE）
   - 示例：`FEATURE_PAYMENT_CHANNEL.md`、`FEATURE_USER_LOGIN.md`

2. **文档保存位置**：
   - 保存到项目根目录
   - 与 `CLAUDE.md` 同级

3. **文档内容结构**：

   ```markdown
   # [功能名称] - 技术方案文档

   > 本文档由 `/xm:init-tech-docs` 命令自动生成
   >
   > 原始文档：<飞书文档链接>或者<技术方案文档路径>
   >
   > 生成时间：<当前日期时间>
   >
   > 分支名称：<git分支名称>

   ## 📋 项目概述

   [从技术方案中提取的项目背景、目标、核心价值]

   ## 🎯 核心功能

   [从技术方案中提取的核心功能点列表]

   ## 🏗️ 技术架构

   [从技术方案中提取的技术栈、架构设计、关键技术点]

   ## 📊 数据模型

   [从技术方案中提取的数据库表结构、实体关系]

   ## 🔧 实施步骤

   [从技术方案中提取的开发步骤或实现计划]

   ## ⚠️ 注意事项

   [从技术方案中提取的注意事项、风险点、边界条件]

   ## 📚 相关文档

   - 原始技术方案：<飞书文档链接>或者<技术方案文档路径>
   - Git分支：<分支名称>
   - 创建时间：<时间>

   ---
   ```

4. **文档生成规则**：
   - 保留技术方案的完整内容作为参考
   - 在文档开头添加结构化的摘要信息
   - 添加元数据（生成时间、分支名称、原始文档路径）
   - 使用Markdown格式，方便阅读和编辑

5. **输出确认信息**：
   ```
   ✅ 项目文档已保存
   - 文件路径：./FEATURE_PAYMENT_CHANNEL.md
   - 文件大小：<文件大小>
   ```

### 步骤六：输出总结信息

```markdown
🎉 技术方案初始化完成！

## 📄 技术方案信息
- 方案名称：支付渠道管理系统
- 原始文档：/Users/username/Documents/技术方案.md
- 项目文档：./FEATURE_PAYMENT_CHANNEL.md ✨

## 🌿 Git分支信息
- 分支名称：feature/zhangsan/payment-channel-management
- 分支类型：feature
- 基于分支：master (最新)

## 📋 TODO清单
- 已创建7个开发任务
- 查看右侧TODO面板开始开发

## ✅ 下一步操作
1. 查看 `FEATURE_PAYMENT_CHANNEL.md` 了解详细技术方案
2. 按TODO清单顺序开始开发
3. 开发过程中参考项目文档中的架构设计和注意事项
4. 完成开发后使用 `/xm:gitcommit` 提交代码

💡 提示：
- 项目文档已保存到根目录，可随时查阅
- 该文档会随代码一起提交到git仓库
- 建议在PR中引用该文档作为技术方案说明
```

## 注意事项

1. **不生成代码**：
   - 本命令只负责读取方案、创建分支、生成TODO清单、保存项目文档
   - **不会自动创建任何代码文件、配置文件、目录结构**
   - 开发人员需要根据TODO清单手动编写代码

2. **项目文档管理**：
   - 会在项目根目录创建 `FEATURE_<功能名称>.md` 文件
   - 该文档包含完整的技术方案内容，作为开发参考
   - 该文档应该随代码一起提交到git仓库
   - 不会修改原始技术方案文档

3. **分支创建前置条件**：
   - 工作区必须干净（无未提交更改）
   - 必须能成功拉取远程master分支
   - 必须配置了git user.name

4. **TODO清单管理**：
   - TODO清单仅作为开发指引，不强制执行顺序
   - 开发人员可以根据实际情况调整任务顺序
   - 建议完成一个任务后及时标记为completed

5. **智能解析限制**：
   - 如果技术方案文档结构不规范，可能无法准确提取所有信息
   - 如果无法识别实施步骤，会生成基础的默认TODO清单
   - 建议技术方案文档包含清晰的开发步骤或实施计划章节

6. **文档命名冲突**：
   - 如果项目根目录已存在同名文档文件，会询问是否覆盖
   - 建议每个功能使用唯一的功能名称以避免冲突

## 示例

### 示例1：使用飞书文档链接（推荐）

```bash
/xm:init-tech-docs https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
```

**输出**：
```
📖 开始读取技术方案文档...

✅ 飞书文档获取成功
- 文档链接：https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
- 文档格式：Markdown（已转换）

📊 开始解析技术方案...

✅ 分支创建成功
- 分支类型：feature
- 开发者：zhangsan
- 分支名称：feature/zhangsan/payment-channel-mgmt
- 基于分支：master (最新)

📋 已生成开发TODO清单（共7项任务）

待完成任务：
1. 执行支付渠道表DDL脚本
2. 创建PaymentChannel Entity
3. 实现PaymentChannelRepository接口
4. 实现PaymentChannelService业务逻辑
5. 实现PaymentChannelController接口
6. 编写支付渠道相关单元测试
7. 更新API接口文档

✅ 项目文档已保存
- 文件路径：./FEATURE_PAYMENT_CHANNEL.md
- 文件大小：15.2 KB

🎉 技术方案初始化完成！

## 📄 技术方案信息
- 方案名称：支付渠道管理系统
- 原始文档：/Users/zhangsan/Documents/支付渠道管理技术方案.md
- 项目文档：./FEATURE_PAYMENT_CHANNEL.md ✨

## 🌿 Git分支信息
- 分支名称：feature/zhangsan/payment-channel-mgmt
- 分支类型：feature
- 基于分支：master (最新)

## 📋 TODO清单
- 已创建7个开发任务
- 查看右侧TODO面板开始开发

## ✅ 下一步操作
1. 查看 `FEATURE_PAYMENT_CHANNEL.md` 了解详细技术方案
2. 按TODO清单顺序开始开发
3. 开发过程中参考项目文档中的架构设计和注意事项
4. 完成开发后使用 `/xm:gitcommit` 提交代码

💡 提示：
- 项目文档已保存到根目录，可随时查阅
- 该文档会随代码一起提交到git仓库
- 建议在PR中引用该文档作为技术方案说明
```

### 示例2：使用本地文件路径（备选方式）

```bash
/xm:init-tech-docs /Users/zhangsan/Documents/支付渠道管理技术方案.md
```

**输出**：
```
📖 开始读取技术方案文档...

✅ 文件读取成功
- 文件路径：/Users/zhangsan/Documents/支付渠道管理技术方案.md
- 文件格式：Markdown

📊 开始解析技术方案...

✅ 分支创建成功
- 分支类型：feature
- 开发者：zhangsan
- 分支名称：feature/zhangsan/payment-channel-mgmt
- 基于分支：master (最新)
...
```

### 示例3：缺少飞书应用配置

```bash
/xm:init-tech-docs https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
```

**输出**：
```
📖 开始读取技术方案文档...

❌ 错误：缺少飞书应用配置

请确保飞书应用已在"权限管理"中添加以下权限：
- wiki:wiki:readonly（查看知识库信息）
- docx:document:readonly（查看文档）

如需配置，访问 https://open.feishu.cn/
```

### 示例4：工作区有未提交更改

```bash
/xm:init-tech-docs https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
```

**输出**：
```
📖 开始读取技术方案文档...

✅ 飞书文档获取成功
- 文档链接：https://summerfarm.feishu.cn/wiki/IQdywe11Gi437gkMgpScEyxtnld
- 文档格式：Markdown（已转换）

📊 开始解析技术方案...

⚠️ 检测到未提交的更改

请先处理以下选项之一：
1. 提交当前更改：git add . && git commit -m "..."
2. 暂存当前更改：git stash
3. 放弃当前更改：git reset --hard

之后再运行此命令。
```
