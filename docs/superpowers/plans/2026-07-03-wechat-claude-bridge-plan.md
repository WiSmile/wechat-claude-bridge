# 微信 ClawBot ↔ Claude Code 桥接 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 通过 weixin-agent-sdk + claude-pty-acp 将 iPhone 微信连接至本地 Claude Code (DeepSeek 后端)

**Architecture:** weixin-agent-sdk 负责微信 iLink API 侧的长轮询和消息收发；claude-pty-acp 通过 PTY 驱动本地 `claude` 进程作为 ACP agent，自动继承现有 DeepSeek 配置。二者通过 ACP 协议 (JSON-RPC over stdio) 通信。

**Tech Stack:** Node.js >= 22, TypeScript, ACP (Agent Client Protocol), Claude Code 2.1.199, DeepSeek API

## Global Constraints

- 不使用 Anthropic API / 不需要 Claude 账号
- 推理走现有 DeepSeek 配置 (`ANTHROPIC_BASE_URL: https://api.deepseek.com/anthropic`)
- 桥接服务仅绑 127.0.0.1
- Claude Code >= 2.1.80 (当前 2.1.199 ✓)
- Node.js >= 20 (需要 >= 22 for weixin-agent-sdk)
- iPhone 微信 iOS 最新版 + ClawBot 插件已启用

---

### Task 1: 环境检查

**Files:**
- Create: `logs/.gitkeep`

- [ ] **Step 1: 检查 Node.js 版本**

```bash
node --version
```

Expected: >= v22.0.0。如果低于 22，需要先升级 Node。

- [ ] **Step 2: 检查 Claude Code 版本和配置**

```bash
claude --version
```

Expected: >= 2.1.80 (当前 2.1.199 ✓)

- [ ] **Step 3: 验证 DeepSeek 配置可用**

```bash
cat ~/.claude/settings.json | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['env']['ANTHROPIC_BASE_URL'])"
```

Expected: `https://api.deepseek.com/anthropic`

- [ ] **Step 4: 创建 logs 目录**

```bash
mkdir -p logs
touch logs/.gitkeep
```

- [ ] **Step 5: Commit**

```bash
git add logs/.gitkeep
git commit -m "chore: 创建工作空间基础目录结构"
```

---

### Task 2: 创建 .gitignore

**Files:**
- Create: `.gitignore`

- [ ] **Step 1: Write .gitignore**

```bash
cat > .gitignore << 'EOF'
# 依赖
node_modules/

# 日志
logs/*.log
!logs/.gitkeep

# 微信登录凭据 (敏感信息)
.weixin-token.json
auth.json

# 环境变量
.env
.env.local

# 构建产物
dist/

# OS
.DS_Store
Thumbs.db

# IDE
.vscode/
.idea/
EOF
```

- [ ] **Step 2: Commit**

```bash
git add .gitignore
git commit -m "chore: add .gitignore"
```

---

### Task 3: 安装 weixin-agent-sdk

**Files:**
- Create: `package.json`

- [ ] **Step 1: 初始化 package.json**

```bash
npm init -y
```

- [ ] **Step 2: 安装 weixin-agent-sdk**

```bash
npm install weixin-agent-sdk
```

Expected: weixin-agent-sdk@0.5.0 安装成功

- [ ] **Step 3: 验证安装**

```bash
npx weixin-acp --help
```

Expected: 显示帮助信息（包含 `login`, `start` 等子命令）

- [ ] **Step 4: Commit**

```bash
git add package.json package-lock.json
git commit -m "chore: install weixin-agent-sdk v0.5.0"
```

---

### Task 4: 克隆并构建 claude-pty-acp

**Files:**
- Create: `bridge/claude-pty-acp/` (cloned repo)

- [ ] **Step 1: 克隆仓库**

```bash
git clone https://github.com/ClayCheung/claude-pty-acp.git bridge/claude-pty-acp
```

- [ ] **Step 2: 安装依赖并构建**

```bash
cd bridge/claude-pty-acp
npm install
npm run build
cd ../..
```

Expected: `dist/index.js` 生成成功

- [ ] **Step 3: 验证 claude-pty-acp 可启动**

```bash
node bridge/claude-pty-acp/dist/index.js --help 2>&1 || echo "ACP agent starts via stdio, no --help flag expected"
```

确认进程可以启动（它作为 stdio ACP agent，会等待 JSON-RPC 输入，Ctrl+C 退出即可）

- [ ] **Step 4: Commit**

```bash
git add bridge/
git commit -m "chore: add claude-pty-acp bridge adapter"
```

---

### Task 5: 微信扫码登录 (需要你手动操作)

**This task requires manual action — you need your iPhone to scan the QR code.**

- [ ] **Step 1: 启动微信登录**

```bash
npx weixin-acp login
```

终端会显示一个二维码。

- [ ] **Step 2: 用 iPhone 微信扫码**

打开 iPhone 微信 → 扫描终端中的二维码 → 确认授权登录。

Expected: 终端显示 "Login successful" 或类似确认信息。登录凭据保存在本地。

- [ ] **Step 3: 验证登录状态**

```bash
ls -la .weixin-token.json 2>/dev/null || ls -la ~/.weixin-token.json 2>/dev/null || echo "check weixin-acp config"
```

确认 token 文件已生成。

---

### Task 6: 启动桥接并验证端到端

**This task requires manual testing — you need to send a message from WeChat.**

- [ ] **Step 1: 启动桥接服务**

```bash
npx weixin-acp start -- node $(pwd)/bridge/claude-pty-acp/dist/index.js
```

进程会保持运行，轮询微信消息。

- [ ] **Step 2: 发送测试消息**

在 iPhone 微信中，找到「微信 ClawBot」对话，发送：

> 你好，你现在的工作目录是哪里？

- [ ] **Step 3: 验证回复**

预期回复：Claude Code 会回复当前工作目录路径，确认它工作在 `vince_wechat_bot` 目录下。

- [ ] **Step 4: 验证文件读写能力**

在微信中发送：

> 在 memory/ 目录下创建一个 test.md，内容写 "微信桥接测试成功，时间戳 2026-07-03"

然后检查文件是否创建：

```bash
cat memory/test.md
```

Expected: 文件内容为 "微信桥接测试成功，时间戳 2026-07-03"

---

### Task 7: 创建工作空间目录结构

**Files:**
- Create: `knowledge/daily/.gitkeep`, `knowledge/topics/.gitkeep`, `knowledge/sessions/.gitkeep`, `knowledge/inbox/.gitkeep`
- Create: `config/.gitkeep`

- [ ] **Step 1: 创建所有目录**

```bash
mkdir -p knowledge/daily
mkdir -p knowledge/topics
mkdir -p knowledge/sessions
mkdir -p knowledge/inbox
mkdir -p config
mkdir -p memory
mkdir -p docs/superpowers/specs
mkdir -p docs/superpowers/plans
```

- [ ] **Step 2: 创建 .gitkeep 文件**

```bash
touch knowledge/daily/.gitkeep
touch knowledge/topics/.gitkeep
touch knowledge/sessions/.gitkeep
touch knowledge/inbox/.gitkeep
touch config/.gitkeep
```

- [ ] **Step 3: Commit**

```bash
git add knowledge/ config/ memory/ docs/
git commit -m "chore: create workspace directory structure"
```

---

### Task 8: 编写启动脚本

**Files:**
- Create: `start.sh`

- [ ] **Step 1: 创建启动脚本**

```bash
cat > start.sh << 'EOF'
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
    echo "错误: claude-pty-acp 未构建，请先运行:"
    echo "  cd bridge/claude-pty-acp && npm install && npm run build"
    exit 1
fi

echo "启动桥接服务..."
npx weixin-acp start -- node "$ACP_ADAPTER"
EOF

chmod +x start.sh
```

- [ ] **Step 2: 验证脚本可执行**

```bash
bash -n start.sh && echo "语法检查通过"
```

- [ ] **Step 3: Commit**

```bash
git add start.sh
git commit -m "feat: add start.sh bridge launch script"
```

---

### Task 9: 编写 README

**Files:**
- Create: `README.md`

- [ ] **Step 1: Write README**

```bash
cat > README.md << 'EOF'
# Vince 的微信 Claude Code 桥接

通过微信 ClawBot 插件连接本地 Claude Code，实现微信中与 AI 对话，支持长期记忆。

## 架构

```
iPhone 微信 (ClawBot) → iLink API → weixin-agent-sdk → claude-pty-acp → Claude Code (DeepSeek)
```

## 前置条件

- Node.js >= 22
- Claude Code >= 2.1.80
- iPhone 微信 + ClawBot 插件已启用

## 快速开始

```bash
# 1. 安装依赖
npm install
cd bridge/claude-pty-acp && npm install && npm run build && cd ../..

# 2. 首次登录（扫码）
npx weixin-acp login

# 3. 启动
./start.sh
```

## 工作空间结构

```
vince_wechat_bot/
├── memory/          # Claude Code 原生记忆（自动管理）
├── knowledge/       # 长期知识库
│   ├── daily/       # 按日期记录
│   ├── topics/      # 按话题笔记
│   ├── sessions/    # 会话归档
│   └── inbox/       # 待整理
├── bridge/          # 桥接适配器
├── config/          # 配置文件
└── logs/            # 运行日志
```

## 常用微信指令

| 指令 | 效果 |
|------|------|
| 新会话 | 归档当前上下文，开始新对话 |
| 记一下：xxx | 写入长期记忆 |
| 之前聊过的 xxx | 搜索记忆和归档 |
EOF
```

- [ ] **Step 2: Commit**

```bash
git add README.md
git commit -m "docs: add README"
```

---

## 实施顺序

```
Task 1 (环境检查) → Task 2 (.gitignore)
                  → Task 3 (weixin-agent-sdk) ─┐
                  → Task 4 (claude-pty-acp)   ─┤
                                               ├→ Task 5 (扫码登录) → Task 6 (端到端验证)
                                               │
                  → Task 7 (目录结构) ──────────┘
                  → Task 8 (启动脚本)
                  → Task 9 (README)
```

Task 1-4 可并行，Task 5 需要人工扫码，Task 6 是端到端验证里程碑。
