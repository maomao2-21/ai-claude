#!/usr/bin/env python3
"""
XMind文件解析器 - 将XMind思维导图转换为Markdown格式
"""
import json
import sys
import zipfile
from pathlib import Path


def parse_topic(topic, level=0):
    """递归解析主题节点"""
    indent = '  ' * level
    title = topic.get('title', '(无标题)')

    # 根据层级使用不同的Markdown标记
    if level == 0:
        output = f"## {title}\n\n"
    else:
        output = f"{indent}- {title}\n"

    # 递归处理子节点
    children = topic.get('children', {}).get('attached', [])
    for child in children:
        output += parse_topic(child, level + 1)

    return output


def parse_xmind(xmind_path):
    """解析XMind文件并返回Markdown格式内容"""
    xmind_path = Path(xmind_path)

    if not xmind_path.exists():
        raise FileNotFoundError(f"XMind文件不存在: {xmind_path}")

    # XMind文件是ZIP压缩包
    with zipfile.ZipFile(xmind_path, 'r') as zip_ref:
        # 读取content.json
        with zip_ref.open('content.json') as f:
            data = json.load(f)

    markdown_output = f"# {xmind_path.stem}\n\n"
    markdown_output += f"> 来源: {xmind_path.name}\n\n"

    # 解析每个sheet
    for sheet in data:
        sheet_title = sheet.get('title', 'Untitled Sheet')
        if sheet_title != 'sheet':  # 跳过默认sheet名
            markdown_output += f"# {sheet_title}\n\n"

        root_topic = sheet.get('rootTopic', {})
        markdown_output += parse_topic(root_topic)
        markdown_output += "\n"

    return markdown_output


if __name__ == '__main__':
    if len(sys.argv) != 2:
        print("用法: python3 xmind_parser.py <xmind文件路径>")
        sys.exit(1)

    xmind_file = sys.argv[1]

    try:
        markdown = parse_xmind(xmind_file)
        print(markdown)
    except Exception as e:
        print(f"错误: {e}", file=sys.stderr)
        sys.exit(1)
