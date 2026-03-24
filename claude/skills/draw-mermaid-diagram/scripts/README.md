# draw-mermaid-diagram Scripts

此目录包含了 `draw-mermaid-diagram` 技能所需的工具脚本。

## 脚本列表

### 1. check-env.js - 环境检查

检查是否已安装所有必要的依赖。

**用法：**

```bash
node scripts/check-env.js
```

**输出：**

```
🔍 检查 draw-mermaid-diagram 技能所需依赖

==================================================

✓ 检查 Node.js
  ✅ 已安装: v23.11.0

✓ 检查 mermaid-cli (关键依赖)
  ✅ 已安装: 11.12.0

==================================================

✅ 所有依赖已安装，可以使用 draw-mermaid-diagram 技能
```

**返回码：**
- 0: 所有依赖已安装
- 1: 某些依赖缺失

---

### 2. validate.js - Mermaid 代码语法校验

对 Mermaid 代码进行语法校验。

**重要说明：**
- 此脚本**仅负责校验**，不负责修复
- 如果校验失败，脚本返回清晰的错误信息
- 修复由大模型（Claude）根据错误信息进行
- 修复后的代码再次提交校验，循环直到通过（最多 3 次重试）

**用法：**

```bash
# 方式 1: 从命令行参数传入代码
node scripts/validate.js "flowchart TD; A-->B"

# 方式 2: 从文件管道传入
cat diagram.mmd | node scripts/validate.js

# 方式 3: 使用文件
node scripts/validate.js < diagram.mmd
```

**返回值（JSON 格式）：**

校验成功：
```json
{
  "valid": true,
  "error": null
}
```

校验失败：
```json
{
  "valid": false,
  "error": "Error: Parse error on line 3:"
}
```

**字段说明：**

| 字段 | 类型 | 说明 |
|------|------|------|
| `valid` | boolean | 代码是否有效 |
| `error` | string | 错误信息（仅当 valid=false 时） |

**返回码：**
- 0: 校验通过（valid=true）
- 1: 校验失败（valid=false）

---

## 工作流程

此脚本在 Claude 的 draw-mermaid-diagram 技能中的使用流程：

```
1. Claude 生成 Mermaid 代码
         ↓
2. 调用 validate.js 进行校验（最多 3 次）
         ↓
3. 校验通过？
   ├─ 是 → 返回代码给用户 ✅
   └─ 否 → 返回错误信息给 Claude
         ↓
4. Claude 根据错误信息修改代码
         ↓
5. 再次调用 validate.js 校验（重试计数）
         ↓
6. 循环直到校验通过 OR 超过最大重试次数
         ↓
7. 超过最大重试次数？
   ├─ 是 → 返回最后的错误信息和代码，让用户手动修复
   └─ 否 → 返回修复后的代码给用户 ✅
```

**最大重试次数限制：3 次**

防止无限循环，确保如果反复修复仍然无法通过校验，会提示用户手动审查代码。

## 常见错误和修复建议

### 1. 保留字冲突 - classDef 中使用了保留字

**错误示例：**
```
Error: Parse error on line 3:
... classDef end fill:#ffebee,stroke:#c62828
```

**修复方法：**
```mermaid
# ❌ 错误
classDef end fill:#ffebee,stroke:#c62828

# ✅ 正确
classDef endClass fill:#ffebee,stroke:#c62828
A[节点]:::endClass
```

**保留关键字列表：**
```
end, start, begin, class, def, function, loop,
rect, alt, else, opt, par, seq, strict, graph,
flowchart, if, then, do, while, for, return,
switch, case, try, catch, finally, throw
```

### 2. 括号或引号不匹配

**错误示例：**
```
Error: Parse error on line 2:
... A[开始] --> B[处理
```

**修复方法：**
检查所有 `[...]` 括号是否正确配对。

### 3. 箭头语法错误

**错误示例：**
```
Error: Parse error on line 2:
... A -> B  (此处应该用 -->)
```

**修复方法：**
查看对应图表类型的语法文档中关于箭头的说明。

---

## 在 SKILL 中使用这些脚本

### 初始化：检查环境

```javascript
const { execSync } = require('child_process');

try {
  execSync('node scripts/check-env.js', { stdio: 'inherit' });
} catch (error) {
  console.error('❌ 环境检查失败，请先安装依赖:\n  npm install -g @mermaid-js/mermaid-cli');
  process.exit(1);
}
```

### 生成代码后：进行校验（带重试限制）

```javascript
const { execSync } = require('child_process');

function validateWithRetry(mermaidCode, maxRetries = 3) {
  let attempts = 0;
  let currentCode = mermaidCode;

  while (attempts < maxRetries) {
    attempts++;

    try {
      const result = JSON.parse(
        execSync(`node scripts/validate.js "${currentCode}"`, {
          encoding: 'utf-8'
        })
      );

      if (result.valid) {
        // ✅ 校验通过
        console.log(`✅ 第 ${attempts} 次尝试：代码通过校验`);
        return { valid: true, code: currentCode };
      } else {
        // ❌ 校验失败
        console.error(`❌ 第 ${attempts} 次尝试失败:\n`, result.error);

        if (attempts < maxRetries) {
          console.log(`\n💡 重试中... (${attempts}/${maxRetries})\n`);
          // Claude 将根据错误信息修改代码后继续循环
          return { valid: false, code: currentCode, error: result.error, retry: true };
        } else {
          // 达到最大重试次数
          console.error(`\n❌ 已达到最大重试次数 (${maxRetries})，无法自动修复`);
          console.error('💡 请手动审查代码并进行修复');
          return { valid: false, code: currentCode, error: result.error, maxRetriesReached: true };
        }
      }
    } catch (error) {
      console.error('脚本执行错误:', error.message);
      process.exit(1);
    }
  }
}

// 使用示例
const result = validateWithRetry(mermaidCode, 3);
if (result.valid) {
  // 返回代码给用户
} else if (result.maxRetriesReached) {
  // 提示用户手动修复
}
```

### 修复循环（最多 3 次）

1. Claude 生成代码
2. 调用 validate.js 进行校验
3. 如果失败，根据错误信息修改代码
4. 重新调用 validate.js
5. 循环直到：
   - ✅ 校验通过 → 返回代码给用户
   - ❌ 超过 3 次重试 → 返回最后的错误信息，提示用户手动修复

---

## 故障排查

### Q: 运行脚本时报 "mmdc: command not found"

**A:** 需要全局安装 mermaid-cli

```bash
npm install -g @mermaid-js/mermaid-cli
```

然后运行 `check-env.js` 验证：

```bash
node scripts/check-env.js
```

### Q: 修复后的代码仍然无法通过校验

**A:** 某些错误无法自动修复。请查看 `error` 字段中的详细错误信息，并参考 [flowchart.md](../docs/flowchart.md) 修复语法。

### Q: 如何只检查，不自动修复？

**A:** 目前脚本会自动进行修复。如果只想检查，可以检查返回值中的 `fixed` 字段确认是否进行了修复。
