# Java类注释生成Skill（自动触发版）

## 概述

这是一个专为Java开发者设计的Claude Skill，能够在Claude新建Java类文件时自动触发并生成符合标准的Javadoc类注释。该技能确保代码注释的规范性和一致性，提高代码可读性和维护性。

## 功能特性

- ✅ **自动触发**：新建Java文件时自动触发，无需手动调用
- ✅ **标准Javadoc格式**：生成符合Java标准的类级别注释
- ✅ **智能作者处理**：自动获取git配置并规范化处理作者名称
- ✅ **精确时间戳**：使用当前系统时间，精确到分钟
- ✅ **版本管理**：默认版本号1.0，支持后续版本迭代
- ✅ **智能描述生成**：基于类名模式自动生成功能描述
- ✅ **智能识别**：自动识别需要添加注释的Java类
- ✅ **静默执行**：后台自动处理，不影响开发流程

## 触发机制

### 自动触发条件
- 在Claude中创建新的Java文件（.java扩展名）
- 文件中包含public class定义
- 文件尚未有标准Javadoc类注释

### 触发时机
- 文件创建完成后立即触发
- 自动检测并处理
- 无需任何用户干预

## 注释格式

生成的Javadoc注释严格遵循以下格式：

```java
/**
 * 订单服务类
 * @Author zach
 * @Date 2024/2/26 13:55
 * @Version 1.0
 */
```

## 智能描述生成

Skill会基于类名后缀自动生成合理的功能描述：

| 类名模式 | 自动生成的描述 |
|---------|---------------|
| UserService | UserService服务 |
| OrderController | OrderController控制器 |
| UserRepository | UserRepository数据访问层 |
| CustomerEntity | CustomerEntity实体类 |
| ProductDto | ProductDto数据传输对象 |
| ConfigUtil | ConfigUtil工具类 |
| CacheManager | CacheManager管理器 |

## 使用方法

### 1. 自动使用（推荐）
在Claude中创建新的Java文件时，Skill会自动触发：

```java
// 你在Claude中输入：
public class UserService {
    // 你的代码
}
```

Skill会自动将其转换为：

```java
/**
 * UserService服务
 * @Author zach
 * @Date 2024/2/26 13:55
 * @Version 1.0
 */
public class UserService {
    // 你的代码
}
```

### 2. 手动调用（可选）
如需手动处理已有文件：

```
/skill java-class-comment
```

### 3. 直接运行脚本

```bash
cd claude/skills/java-class-comment
npm install
npm start
```

## 作者名称处理规则

### 获取方式
- **强制使用**：必须通过执行 `git config user.name` 命令获取当前git配置的用户名
- **获取失败处理**：如果无法获取git用户名，使用默认值 "author"

### 处理规则
1. **转换为小写**：所有字符转换为小写
2. **中文转拼音**：
   - 张 → zhang
   - 李 → li
   - 王 → wang
   - 等等...
3. **长度限制**：
   - 名称长度 ≤ 10字符：保持完整处理后的名称
   - 名称长度 > 10字符：使用首字母缩写

### 示例
```
"张三"     → "zhangsan"
"ZhangChi" → "zhangchi"
"李四五"   → "lsw" (长度过长时使用缩写)
```

## 时间格式

- **格式**：YYYY/MM/DD HH:mm
- **示例**：2024/2/26 13:55
- **精度**：精确到分钟
- **时区**：使用系统本地时区

## 版本管理

- **默认版本**：1.0
- **格式**：主版本号.次版本号
- **扩展性**：未来可支持自定义版本号

## 执行流程

1. **文件扫描**：递归扫描当前目录下的所有.java文件
2. **过滤处理**：跳过node_modules、target、.git等目录
3. **需求识别**：检查每个Java类是否已有标准Javadoc注释
4. **交互输入**：为需要注释的类获取功能描述
5. **注释生成**：生成符合规范的Javadoc注释
6. **文件更新**：将注释插入到类定义的正确位置

## 输出示例

```
🔍 搜索Java文件...
✅ 找到 5 个Java文件
📝 发现 3 个文件需要添加类注释:
  - src/main/java/com/example/OrderService.java
  - src/main/java/com/example/UserController.java
  - src/main/java/com/example/DataProcessor.java

📄 处理文件: src/main/java/com/example/OrderService.java
  类名: OrderService
  描述: 订单服务类
✅ 已为 OrderService 添加类注释

📄 处理文件: src/main/java/com/example/UserController.java
  类名: UserController
  描述: 用户控制器类
✅ 已为 UserController 添加类注释

🎉 Java类注释生成完成！
📊 处理统计:
  - 总Java文件数: 5
  - 需要添加注释: 3
  - 作者: zach
  - 生成时间: 2024/2/26 13:55
```

## 技术实现

### 核心技术栈
- **Node.js**: JavaScript运行环境
- **文件系统API**: 读取和写入Java文件
- **子进程执行**: 获取git配置信息
- **正则表达式**: 匹配Java类定义

### 关键算法
1. **作者名称处理算法**：智能处理中英文混合的作者名
2. **注释位置算法**：精确定位类定义并插入注释
3. **文件扫描算法**：高效递归扫描项目文件

## 配置选项

### 环境变量
```bash
# 自定义版本号（可选）
export JAVA_COMMENT_VERSION="2.0"

# 自定义作者名（可选）
export JAVA_COMMENT_AUTHOR="custom-author"
```

### 忽略目录
默认忽略以下目录：
- `node_modules/`
- `target/`
- `.git/`
- `build/`

## 注意事项

1. **Git配置**：确保已正确配置git用户名
2. **文件权限**：确保有足够权限修改Java文件
3. **代码备份**：建议在执行前备份重要代码
4. **注释质量**：生成的注释需要开发者根据实际情况调整功能描述

## 故障排除

### 常见问题

**Q: 无法获取git用户名？**
A: 检查git配置或设置环境变量 `JAVA_COMMENT_AUTHOR`

**Q: 注释位置不正确？**
A: 确保Java文件格式正确，类定义使用标准格式

**Q: 中文字符处理异常？**
A: 确保文件编码为UTF-8

## 扩展功能

### 未来计划
- [ ] 支持自定义注释模板
- [ ] 支持方法级别注释生成
- [ ] 集成更多代码规范检查
- [ ] 支持批量导入功能描述

## 贡献指南

欢迎提交Issue和Pull Request来改进这个技能！

## 许可证

MIT License