#!/bin/bash
# 微信 ClawBot → Claude Code 桥接启动脚本
# 使用 weixin-agent-sdk + claude-pty-acp

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ACP_ADAPTER="$SCRIPT_DIR/bridge/claude-pty-acp/dist/index.js"

echo "=== 微信 ClawBot → Claude Code 桥接 ==="
echo "工作空间: $SCRIPT_DIR"
echo "ACP 适配器: $ACP_ADAPTER"
echo ""

if [ ! -f "$ACP_ADAPTER" ]; then
    echo "错误: claude-pty-acp 未安装，请先运行:"
    echo "  cd bridge/claude-pty-acp && npm install"
    exit 1
fi

echo "启动桥接服务..."
npx weixin-acp start -- node "$ACP_ADAPTER"
