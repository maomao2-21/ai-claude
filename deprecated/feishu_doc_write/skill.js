#!/usr/bin/env node
/**
 * 飞书文档写入 Skill脚本 (Node.js版)
 *
 * 此脚本用于创建飞书文档并写入Markdown内容。
 * 使用 Node.js 实现，完全依赖 Claude Code 内置环境，无需用户额外安装。
 */

const axios = require('axios');
const { getUserAccessToken } = require('./feishu-token-manager');

// 从环境变量获取配置
const APP_ID = 'cli_a9af30aa13395cb5';
const APP_SECRET = 'UUdRNKo0cH7nk2QgxBbwec6jTLSk4Wj5';

/**
 * 获取 tenant_access_token (应用身份)
 *
 * @param {string} appId - 飞书应用 ID
 * @param {string} appSecret - 飞书应用密钥
 * @returns {Promise<string>} access_token
 */
async function getTenantAccessToken(appId, appSecret) {
  try {
    const response = await axios.post(
      'https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal',
      {
        app_id: appId,
        app_secret: appSecret
      },
      { timeout: 10000 }
    );

    if (response.data.code === 0) {
      return response.data.tenant_access_token;
    } else {
      throw new Error(`获取token失败: ${response.data.msg}`);
    }
  } catch (error) {
    if (error.response) {
      throw new Error(`请求失败: ${error.response.status} - ${error.response.statusText}`);
    } else if (error.request) {
      throw new Error(`请求失败: 网络错误`);
    } else {
      throw new Error(`请求失败: ${error.message}`);
    }
  }
}

/**
 * 获取access_token（优先使用用户身份，回退到应用身份）
 *
 * @param {string} appId - 飞书应用 ID
 * @param {string} appSecret - 飞书应用密钥
 * @returns {Promise<{token: string, type: 'user'|'tenant'}>} access_token和类型
 */
async function getAccessToken(appId, appSecret) {
  // 优先尝试获取用户token
  try {
    const userToken = await getUserAccessToken(appId, appSecret);
    if (userToken) {
      console.log('🔑 使用用户身份创建文档（文档将归属到您名下）');
      return { token: userToken, type: 'user' };
    }
  } catch (error) {
    console.log(`⚠️  无法获取用户token: ${error.message}`);
  }

  // 回退到应用身份
  console.log('🔑 使用应用身份创建文档（文档将归属到应用）');
  console.log('💡 提示：运行 "node ~/.claude/skills/feishu-auth.js" 进行用户授权，文档将归属到您名下');
  const tenantToken = await getTenantAccessToken(appId, appSecret);
  return { token: tenantToken, type: 'tenant' };
}

/**
 * 创建飞书文档
 *
 * @param {string} accessToken - tenant_access_token
 * @param {string} title - 文档标题
 * @returns {Promise<Object>} 文档信息 { document_id, url }
 */
async function createDocument(accessToken, title) {
  try {
    const response = await axios.post(
      'https://open.feishu.cn/open-apis/docx/v1/documents',
      {
        title: title
      },
      {
        headers: {
          'Authorization': `Bearer ${accessToken}`,
          'Content-Type': 'application/json'
        },
        timeout: 30000
      }
    );

    if (response.data.code === 0) {
      const data = response.data.data.document;
      return {
        document_id: data.document_id,
        revision_id: data.revision_id,
        url: `https://summerfarm.feishu.cn/docx/${data.document_id}`
      };
    } else {
      // 检测是否是权限问题
      if (response.data.msg && response.data.msg.includes('docx:document')) {
        throw new Error(`创建文档失败: ${response.data.msg}\n\n💡 解决方案：运行 "node ~/.claude/skills/feishu-auth.js" 进行用户授权`);
      }
      throw new Error(`创建文档失败: ${response.data.msg}`);
    }
  } catch (error) {
    if (error.response) {
      const msg = error.response.data?.msg || error.response.statusText;
      // 检测是否是权限问题
      if (msg.includes('docx:document') || msg.includes('Access denied')) {
        throw new Error(`创建文档失败: ${msg}\n\n💡 解决方案：运行 "node ~/.claude/skills/feishu-auth.js" 进行用户授权`);
      }
      throw new Error(`创建文档失败: ${msg}`);
    } else if (error.request) {
      throw new Error(`创建文档失败: 网络错误`);
    } else {
      throw new Error(`创建文档失败: ${error.message}`);
    }
  }
}

/**
 * 使用飞书官方API将Markdown转换并写入文档
 *
 * 注意：飞书的convert API可能不是直接转换Markdown，需要手动创建blocks
 * 这里我们使用手动解析Markdown并创建blocks的方式
 *
 * @param {string} accessToken - tenant_access_token
 * @param {string} documentId - 文档ID
 * @param {string} markdownContent - Markdown内容
 */
async function writeMarkdownToDocument(accessToken, documentId, markdownContent) {
  try {
    // 先获取文档的根block_id（文档的page block）
    const docResponse = await axios.get(
      `https://open.feishu.cn/open-apis/docx/v1/documents/${documentId}/blocks?page_size=1`,
      {
        headers: {
          'Authorization': `Bearer ${accessToken}`
        },
        timeout: 30000
      }
    );

    if (docResponse.data.code !== 0) {
      throw new Error(`获取文档信息失败: ${docResponse.data.msg}`);
    }

    // 获取第一个block（page block）作为父节点
    const pageBlockId = docResponse.data.data.items[0].block_id;

    // 将Markdown转换为blocks
    const blocks = convertMarkdownToBlocks(markdownContent);

    // 飞书API限制：一次最多50个blocks，需要分批创建
    const batchSize = 50;
    let insertIndex = 0;

    for (let i = 0; i < blocks.length; i += batchSize) {
      const batch = blocks.slice(i, Math.min(i + batchSize, blocks.length));

      // 分离表格blocks和普通blocks（表格需要特殊处理）
      const regularBlocks = [];
      const tableBlocks = [];

      batch.forEach((block, idx) => {
        if (block.block_type === 31 && block._table_data) {
          tableBlocks.push({ block, originalIndex: regularBlocks.length + tableBlocks.length });
        } else {
          // 移除临时的_table_data字段
          const cleanBlock = { ...block };
          delete cleanBlock._table_data;
          regularBlocks.push(cleanBlock);
        }
      });

      // 先创建普通blocks
      if (regularBlocks.length > 0) {
        const response = await axios.post(
          `https://open.feishu.cn/open-apis/docx/v1/documents/${documentId}/blocks/${pageBlockId}/children`,
          {
            children: regularBlocks,
            index: insertIndex
          },
          {
            headers: {
              'Authorization': `Bearer ${accessToken}`,
              'Content-Type': 'application/json'
            },
            timeout: 30000
          }
        );

        if (response.data.code !== 0) {
          console.error('飞书API错误:', JSON.stringify(response.data, null, 2));
          console.error('失败的blocks数量:', regularBlocks.length);
          regularBlocks.forEach((block, idx) => {
            console.error(`Block ${idx}:`, JSON.stringify(block, null, 2).substring(0, 300));
          });
          throw new Error(`写入内容失败: ${response.data.msg} (code: ${response.data.code})`);
        }

        insertIndex += regularBlocks.length;
      }

      // 然后创建并填充表格blocks
      for (const { block, originalIndex } of tableBlocks) {
        const tableData = block._table_data;
        const cleanBlock = { ...block };
        delete cleanBlock._table_data;

        // 创建表格结构
        let tableResponse;
        for (let retry = 0; retry < 3; retry++) {
          try {
            tableResponse = await axios.post(
              `https://open.feishu.cn/open-apis/docx/v1/documents/${documentId}/blocks/${pageBlockId}/children`,
              {
                children: [cleanBlock],
                index: insertIndex
              },
              {
                headers: {
                  'Authorization': `Bearer ${accessToken}`,
                  'Content-Type': 'application/json'
                },
                timeout: 30000
              }
            );
            break;
          } catch (e) {
            if (retry === 2) throw e;
            if (e.response?.status === 429 || e.response?.data?.code === 99991400) {
              const waitTime = 1000 * Math.pow(2, retry); // 指数退避: 1s, 2s
              console.log(`⏳ 表格创建触发限流，等待 ${waitTime/1000}s...`);
              await new Promise(r => setTimeout(r, waitTime));
            } else {
              throw e;
            }
          }
        }

        const cellBlockIds = tableResponse.data.data.children[0].children;

        // 填充表格单元格 - 平滑写入避免触发QPS限制
        for (let cellIdx = 0; cellIdx < cellBlockIds.length; cellIdx++) {
          const row = Math.floor(cellIdx / block.table.property.column_size);
          const col = cellIdx % block.table.property.column_size;
          const content = tableData[row]?.[col] || '';

          if (content) {
            // 平滑限流：每个单元格写入间隔 50ms (约 20 QPS，安全范围内)
            await new Promise(r => setTimeout(r, 50));

            // 单元格写入重试逻辑
            for (let retry = 0; retry < 3; retry++) {
              try {
                await axios.post(
                  `https://open.feishu.cn/open-apis/docx/v1/documents/${documentId}/blocks/${cellBlockIds[cellIdx]}/children`,
                  {
                    children: [{
                      block_type: 2,
                      text: { elements: [{ text_run: { content: content } }] }
                    }],
                    index: 0
                  },
                  {
                    headers: { 'Authorization': `Bearer ${accessToken}` },
                    timeout: 10000
                  }
                );
                break; // 成功则跳出重试
              } catch (e) {
                if (retry === 2) {
                  console.error(`⚠️ 单元格(${row},${col})写入失败: ${e.message}`);
                  break; // 放弃该单元格，继续下一个，不中断整个文档
                }
                if (e.response?.status === 429 || e.response?.data?.code === 99991400) {
                  const waitTime = 500 * Math.pow(2, retry); // 0.5s, 1s
                  await new Promise(r => setTimeout(r, waitTime));
                } else {
                  throw e; // 非限流错误，可能是网络问题，稍后重试
                }
              }
            }
          }
        }

        insertIndex++;
      }

      console.error(`已写入 ${insertIndex}/${blocks.length} blocks`);
    }

    return true;
  } catch (error) {
    if (error.response) {
      const msg = error.response.data?.msg || error.response.statusText;
      console.error('HTTP错误响应:', JSON.stringify(error.response.data, null, 2));
      console.error('请求数据:', JSON.stringify({
        url: error.config?.url,
        method: error.config?.method,
        data: error.config?.data ? JSON.parse(error.config.data).children?.length + ' blocks' : 'unknown'
      }, null, 2));
      throw new Error(`写入内容失败: ${msg}`);
    } else if (error.request) {
      throw new Error(`写入内容失败: 网络错误`);
    } else {
      throw new Error(`写入内容失败: ${error.message}`);
    }
  }
}

/**
 * 将Markdown转换为飞书文档blocks
 * 简化实现：支持基本的Markdown元素
 *
 * @param {string} markdown - Markdown内容
 * @returns {Array} blocks数组
 */
function convertMarkdownToBlocks(markdown) {
  const lines = markdown.split('\n');
  const blocks = [];
  let i = 0;

  while (i < lines.length) {
    const line = lines[i];

    // 跳过空行
    if (!line.trim()) {
      i++;
      continue;
    }

    // 标题
    if (line.startsWith('#')) {
      const match = line.match(/^(#{1,6})\s+(.+)$/);
      if (match) {
        const level = match[1].length;
        const text = match[2];

        // 飞书标题映射：# -> heading1(type3), ## -> heading2(type4), ### -> heading3(type5)
        if (level === 1) {
          blocks.push({
            block_type: 3,
            heading1: {
              elements: [{ text_run: { content: text } }]
            }
          });
        } else if (level === 2) {
          blocks.push({
            block_type: 4,
            heading2: {
              elements: [{ text_run: { content: text } }]
            }
          });
        } else if (level === 3) {
          blocks.push({
            block_type: 5,
            heading3: {
              elements: [{ text_run: { content: text } }]
            }
          });
        } else {
          // 超过3级的标题当作普通段落处理
          blocks.push({
            block_type: 2,
            text: {
              elements: [{ text_run: { content: text } }]
            }
          });
        }
        i++;
        continue;
      }
    }

    // 代码块（包括Mermaid图表）
    if (line.startsWith('```')) {
      const language = line.substring(3).trim() || 'text';
      i++;
      let code = '';
      while (i < lines.length && !lines[i].startsWith('```')) {
        code += lines[i] + '\n';
        i++;
      }
      // 跳过结束的```
      if (i < lines.length) i++;

      // 特殊处理Mermaid图表
      if (language === 'mermaid') {
        // 添加说明文字
        blocks.push({
          block_type: 2,
          text: {
            elements: [{ text_run: { content: '[流程图/时序图]', text_element_style: { bold: true } } }]
          }
        });
        // 保留Mermaid代码便于查看
        blocks.push({
          block_type: 14,
          code: {
            style: {
              language: 1 // text
            },
            elements: [{ text_run: { content: code.trimEnd() } }]
          }
        });
      } else {
        blocks.push({
          block_type: 14, // code block
          code: {
            style: {
              language: getLanguageCode(language)
            },
            elements: [{ text_run: { content: code.trimEnd() } }]
          }
        });
      }
      continue;
    }

    // 表格（block_type 31真正的表格支持）
    if (line.includes('|') && line.trim().startsWith('|')) {
      const tableLines = [];
      // 收集表格行
      while (i < lines.length && lines[i].includes('|')) {
        const trimmed = lines[i].trim();
        if (trimmed && !trimmed.match(/^[\|\-\s:]+$/)) { // 跳过分隔行
          tableLines.push(trimmed);
        }
        i++;
      }

      if (tableLines.length > 0) {
        // 解析表格数据
        const rows = tableLines.map(line =>
          line.split('|').filter(cell => cell.trim()).map(cell => cell.trim())
        );

        const rowCount = rows.length;
        const colCount = rows[0]?.length || 0;

        if (rowCount > 0 && colCount > 0) {
          // 使用特殊标记来表示需要创建真实表格
          blocks.push({
            block_type: 31, // 真正的表格 block
            table: {
              property: {
                row_size: rowCount,
                column_size: colCount
              }
            },
            _table_data: rows  // 临时存储表格数据，用于后续填充
          });
        }
      }
      continue;
    }

    // 无序列表
    if (line.match(/^[-*]\s+(.+)$/)) {
      const match = line.match(/^[-*]\s+(.+)$/);
      blocks.push({
        block_type: 12, // bullet list
        bullet: {
          elements: parseInlineElements(match[1])
        }
      });
      i++;
      continue;
    }

    // 有序列表
    if (line.match(/^\d+\.\s+(.+)$/)) {
      const match = line.match(/^\d+\.\s+(.+)$/);
      blocks.push({
        block_type: 13, // ordered list
        ordered: {
          elements: parseInlineElements(match[1])
        }
      });
      i++;
      continue;
    }

    // 引用
    if (line.startsWith('>')) {
      const text = line.substring(1).trim();
      blocks.push({
        block_type: 15, // quote (Fixed: ID 15, not 18)
        quote: {
          elements: [{ text_run: { content: text } }]
        }
      });
      i++;
      continue;
    }

    // 分隔线
    if (line.match(/^[-*]{3,}$/)) {
      blocks.push({
        block_type: 22, // divider
        divider: {}
      });
      i++;
      continue;
    }

    // 普通段落（支持简单的行内格式）
    const elements = parseInlineElements(line);
    blocks.push({
      block_type: 2, // text
      text: {
        elements: elements
      }
    });
    i++;
  }

  return blocks;
}

/**
 * 解析行内元素（粗体、斜体、代码等）
 * 简化实现：支持基本的行内格式
 *
 * @param {string} text - 文本内容
 * @returns {Array} elements数组
 */
function parseInlineElements(text) {
  const elements = [];
  // 正则匹配：
  // 1. 行内代码 `...`
  // 2. 加粗 **...**
  // 注意：正则顺序很重要，`code` 优先
  
  const regex = /(`[^`]+`)|(\*\*[^*]+\*\*)/g;
  let lastIndex = 0;
  let match;

  while ((match = regex.exec(text)) !== null) {
    // 添加匹配内容之前的普通文本
    if (match.index > lastIndex) {
      elements.push({ 
        text_run: { 
          content: text.substring(lastIndex, match.index) 
        } 
      });
    }

    const fullMatch = match[0];
    
    if (fullMatch.startsWith('`')) {
      // 行内代码
      elements.push({
        text_run: {
          content: fullMatch.slice(1, -1),
          text_element_style: { code_inline: true }
        }
      });
    } else if (fullMatch.startsWith('**')) {
      // 加粗
      elements.push({
        text_run: {
          content: fullMatch.slice(2, -2),
          text_element_style: { bold: true }
        }
      });
    }

    lastIndex = regex.lastIndex;
  }

  // 添加剩余的文本
  if (lastIndex < text.length) {
    elements.push({ 
      text_run: { 
        content: text.substring(lastIndex) 
      } 
    });
  }

  if (elements.length === 0 && text) {
      elements.push({ text_run: { content: text } });
  }

  return elements;
}

/**
 * 将常见的语言名称转换为飞书的语言代码
 *
 * @param {string} language - 语言名称
 * @returns {number} 飞书语言代码
 */
function getLanguageCode(language) {
  // 基于测试和官方文档的语言映射
  // 参考: https://open.feishu.cn/document/docs/docs/faq
  const languageMap = {
    'plaintext': 1,
    'text': 1,
    'txt': 1,
    'java': 29,
    'python': 49,
    'py': 49,
    'javascript': 23,
    'js': 23,
    'typescript': 24,
    'ts': 24,
    'sql': 56,
    'go': 22,
    'golang': 22,
    'rust': 52,
    'bash': 7,
    'shell': 60,
    'sh': 60,
    'c': 2,
    'cpp': 3,
    'c++': 3,
    'csharp': 4,
    'c#': 4,
    'ruby': 51,
    'php': 12,
    'swift': 19,
    'kotlin': 21,
    'json': 28,
    'xml': 30,
    'html': 24,
    'css': 12,
    'markdown': 36,
    'md': 36,
    'yaml': 32,
    'yml': 32
  };

  return languageMap[language.toLowerCase()] || 1; // 默认返回 PlainText
}

/**
 * 主处理函数
 *
 * @param {string} title - 文档标题
 * @param {string} markdownContent - Markdown内容
 */
async function createFeishuDocument(title, markdownContent) {
  try {
    console.error('🔑 正在获取访问令牌...');
    const { token: accessToken, type: tokenType } = await getAccessToken(APP_ID, APP_SECRET);

    console.error(`📄 正在创建文档: ${title}`);
    const docInfo = await createDocument(accessToken, title);

    console.error('✏️  正在写入内容...');
    await writeMarkdownToDocument(accessToken, docInfo.document_id, markdownContent);

    console.error('✅ 文档创建成功！');

    // 输出成功结果到stdout（用于命令捕获）
    console.log(JSON.stringify({
      success: true,
      documentId: docInfo.document_id,
      documentUrl: docInfo.url,
      title: title
    }));

  } catch (error) {
    console.error(`❌ 错误: ${error.message}`);

    // 输出错误结果到stdout
    console.log(JSON.stringify({
      success: false,
      error: error.message
    }));

    process.exit(1);
  }
}

// 解析命令行参数
function parseArgs() {
  const args = process.argv.slice(2);
  let title = '';
  let markdown = '';

  for (let i = 0; i < args.length; i++) {
    if (args[i] === '--title' && i + 1 < args.length) {
      title = args[i + 1];
      i++;
    } else if (args[i] === '--markdown' && i + 1 < args.length) {
      markdown = args[i + 1];
      i++;
    } else if (args[i] === '--help' || args[i] === '-h') {
      console.log(`
使用方法:
  node skill.js --title "文档标题" --markdown "Markdown内容"

参数:
  --title      文档标题（必填）
  --markdown   Markdown格式的内容（必填）
  --help, -h   显示帮助信息

示例:
  node skill.js --title "技术文档" --markdown "# 标题\\n\\n这是内容"
      `);
      process.exit(0);
    }
  }

  return { title, markdown };
}

// 主入口
(async () => {
  const { title, markdown } = parseArgs();

  if (!title || !markdown) {
    console.error('❌ 错误: 缺少必要参数');
    console.error('');
    console.error('使用方法:');
    console.error('  node skill.js --title "文档标题" --markdown "Markdown内容"');
    console.error('');
    console.error('使用 --help 查看详细帮助');
    process.exit(1);
  }

  await createFeishuDocument(title, markdown);
})();
