#!/usr/bin/env node

/**
 * check-env.js
 * 检查 draw-mermaid-diagram 技能所需的环境依赖
 *
 * 使用方式：
 *   node scripts/check-env.js
 */

const { execSync } = require('child_process');

function checkDependency(name, command, versionFlag = '--version') {
  try {
    const output = execSync(`${command} ${versionFlag}`, {
      encoding: 'utf-8',
      stdio: ['pipe', 'pipe', 'pipe']
    }).trim();
    return { installed: true, version: output };
  } catch {
    return { installed: false, version: null };
  }
}

console.log('🔍 检查 draw-mermaid-diagram 技能所需依赖\n');
console.log('='.repeat(50));

let allOk = true;

// 检查 Node.js
console.log('\n✓ 检查 Node.js');
const nodeCheck = checkDependency('Node.js', 'node');
if (nodeCheck.installed) {
  console.log(`  ✅ 已安装: ${nodeCheck.version}`);
} else {
  console.log('  ❌ 未安装');
  allOk = false;
}

// 检查 mermaid-cli
console.log('\n✓ 检查 mermaid-cli (关键依赖)');
const mmCheck = checkDependency('mermaid-cli', 'mmdc');
if (mmCheck.installed) {
  console.log(`  ✅ 已安装: ${mmCheck.version}`);
} else {
  console.log('  ❌ 未安装');
  console.log('\n  📦 安装命令:');
  console.log('     npm install -g @mermaid-js/mermaid-cli');
  console.log('\n  💡 安装后请重新运行此检查脚本');
  allOk = false;
}

console.log('\n' + '='.repeat(50));

if (allOk) {
  console.log('\n✅ 所有依赖已安装，可以使用 draw-mermaid-diagram 技能\n');
  process.exit(0);
} else {
  console.log('\n❌ 某些依赖未安装，请先完成安装\n');
  process.exit(1);
}
