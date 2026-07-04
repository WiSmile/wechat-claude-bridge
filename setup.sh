#!/bin/bash
# ============================================================
#  微信 ClawBot ↔ Claude Code 桥接 - 一键初始化脚本
# ============================================================
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo ""
echo "============================================"
echo " 微信 ClawBot ↔ Claude Code 桥接 - 初始化"
echo "============================================"
echo ""

# --- 1. 检查 Node.js ---
echo -n "[1/5] 检查 Node.js 版本... "
NODE_VERSION=$(node --version 2>/dev/null | sed 's/v//' | cut -d. -f1)
if [ -z "$NODE_VERSION" ]; then
    echo -e "${RED}未安装 Node.js${NC}"
    echo "请安装 Node.js >= 22: https://nodejs.org"
    exit 1
elif [ "$NODE_VERSION" -lt 22 ]; then
    echo -e "${YELLOW}版本过低 (当前: $(node --version))${NC}"
    echo "请升级 Node.js >= 22: https://nodejs.org"
    exit 1
else
    echo -e "${GREEN}✓ $(node --version)${NC}"
fi

# --- 2. 检查 Claude Code ---
echo -n "[2/5] 检查 Claude Code... "
CLAUDE_VERSION=$(claude --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
if [ -z "$CLAUDE_VERSION" ]; then
    echo -e "${RED}未安装 Claude Code${NC}"
    echo "请安装 Claude Code: npm install -g @anthropic-ai/claude-code"
    exit 1
else
    echo -e "${GREEN}✓ v${CLAUDE_VERSION}${NC}"
fi

# --- 3. 安装依赖 ---
echo "[3/5] 安装项目依赖..."
npm install --silent 2>&1 | tail -1

# --- 4. 安装 claude-pty-acp ---
echo "[4/5] 安装 claude-pty-acp 桥接适配器..."
if [ ! -f bridge/claude-pty-acp/dist/index.js ]; then
    mkdir -p bridge/claude-pty-acp
    npm pack claude-pty-acp --pack-destination /tmp --silent 2>/dev/null
    tar -xzf /tmp/claude-pty-acp-*.tgz -C bridge/claude-pty-acp --strip-components=1
    cd bridge/claude-pty-acp && npm install --omit=dev --silent 2>&1 | tail -1 && cd ../..
    rm /tmp/claude-pty-acp-*.tgz
fi
echo -e "${GREEN}✓ claude-pty-acp 就绪${NC}"

# --- 5. 创建私人目录 ---
echo "[5/5] 创建私人配置目录..."
mkdir -p private memory logs
echo -e "${GREEN}✓ 目录结构就绪${NC}"

echo ""
echo "============================================"
echo " 初始化完成！"
echo "============================================"
echo ""
echo "下一步:"
echo "  1. 扫码登录:  npx weixin-acp login"
echo "  2. 启动桥接:  ./start.sh"
echo ""
echo "启动后在 iPhone 微信中找到 ClawBot 对话即可。"
echo ""
echo "个人数据说明:"
echo "  private/  - 私人配置和笔记 (已加入 .gitignore)"
echo "  memory/   - Claude Code 自动管理的记忆"
echo "  knowledge/ - 你的知识库 (可自由选择是否提交)"
echo ""
