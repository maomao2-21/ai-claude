# 定义基础镜像 (base stage) 用于安装依赖
FROM xianmu-registry-registry.cn-hangzhou.cr.aliyuncs.com/base/python:3.12-slim-fonts-nodejs AS base

# Create claude user
RUN useradd -m -s /bin/bash claude

# Copy the project into the image
ADD .claude/settings.local.json /app/claude-local/settings.json

WORKDIR /app

ENV PIP_INDEX_URL=https://mirrors.aliyun.com/pypi/simple/
ENV PIP_TRUSTED_HOST=mirrors.aliyun.com

ENV NODE_OPTIONS="--max-old-space-size=4096"

RUN npm config set registry https://registry.npmmirror.com && \
    npm i -g @anthropic-ai/claude-code && claude --version

# 设置时区为北京时间
RUN ln -snf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime && \
    echo Asia/Shanghai > /etc/timezone

# Set ownership for app directory and switch to claude user
RUN chown -R claude:claude /app
USER claude