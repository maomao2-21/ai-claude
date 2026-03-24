#!/usr/bin/env node

/**
 * validate.js
 * Mermaid 代码语法校验工具
 *
 * 使用方式：
 *   node scripts/validate.js "flowchart TD; A-->B"
 *   cat code.mmd | node scripts/validate.js
 *
 * 返回值（JSON格式）:
 *   {
 *     "valid": true/false,
 *     "error": "错误信息（仅当valid=false时）"
 *   }
 *
 * 说明：此脚本只负责校验代码语法，不负责修复。
 * 修复由大模型（Claude）根据错误信息进行。
 */

const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');

/**
 * 校验 Mermaid 代码
 * @param {string} code - Mermaid 代码
 * @returns {object} 校验结果
 */
function validateMermaid(code) {
  const rand = Math.random().toString(36).substring(7);
  const tmpDir = process.env.TMPDIR || '/tmp';
  const tempMmd = path.join(tmpDir, `validate-${rand}.mmd`);
  const tempPng = tempMmd.replace('.mmd', '.png');

  try {
    // 写入临时文件
    fs.writeFileSync(tempMmd, code, 'utf-8');

    // 调用 mermaid-cli 进行校验
    execSync(`mmdc -i "${tempMmd}" -o "${tempPng}"`, {
      stdio: 'pipe',
      encoding: 'utf-8'
    });

    // 校验成功，清理临时文件
    fs.existsSync(tempMmd) && fs.unlinkSync(tempMmd);
    fs.existsSync(tempPng) && fs.unlinkSync(tempPng);

    return {
      valid: true,
      error: null
    };
  } catch (error) {
    // 清理临时文件
    fs.existsSync(tempMmd) && fs.unlinkSync(tempMmd);
    fs.existsSync(tempPng) && fs.unlinkSync(tempPng);

    // 提取错误信息
    const errorMsg = error.stderr ? error.stderr.toString() : error.message;
    const errorLines = errorMsg.split('\n');

    // 找到Parse error所在行
    const parseErrorLine = errorLines.find(l => l.includes('Parse error'));
    const errorDetail = parseErrorLine ? parseErrorLine : errorLines[0];

    return {
      valid: false,
      error: errorDetail || errorMsg
    };
  }
}

// 主程序
(async () => {
  let inputCode = '';

  // 1. 从命令行参数获取代码，或从标准输入读取
  if (process.argv[2]) {
    inputCode = process.argv[2];
  } else if (!process.stdin.isTTY) {
    // 从管道读取
    inputCode = fs.readFileSync(0, 'utf-8');
  } else {
    console.error('❌ 错误: 未提供 Mermaid 代码');
    console.error('\n使用方式:');
    console.error('  node scripts/validate.js "你的代码"');
    console.error('  cat code.mmd | node scripts/validate.js');
    process.exit(1);
  }

  // 2. 校验
  const result = validateMermaid(inputCode.trim());

  // 3. 返回 JSON 格式结果
  console.log(JSON.stringify(result, null, 2));

  // 4. 设置退出码
  process.exit(result.valid ? 0 : 1);
})();
