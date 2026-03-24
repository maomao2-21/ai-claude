#!/bin/bash
# 检查云效环境变量是否已设置

if [ -z "$YUNXIAO_TOKEN" ]; then
    echo "❌ 错误: 未设置 YUNXIAO_TOKEN 环境变量"
    echo ""
    echo "请设置云效个人访问令牌:"
    echo "  export YUNXIAO_TOKEN='pt-xxx'"
    echo ""
    echo "获取令牌方法:"
    echo "  1. 登录 https://devops.aliyun.com"
    echo "  2. 进入「个人设置」→「个人访问令牌」"
    echo "  3. 创建令牌，权限需包含「代码管理 - 合并请求 - 读写」"
    exit 1
fi

echo "✅ YUNXIAO_TOKEN 已配置"
exit 0
