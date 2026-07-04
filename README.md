# 微信 ClawBot ↔ Claude Code 桥接

通过微信官方 ClawBot 插件连接本地 Claude Code，在微信中与 AI 对话，拥有完整的工具能力（文件读写、命令执行、网络搜索等）和长期记忆。

## 工作原理

```
iPhone 微信 (ClawBot 插件)
    │  iLink API (HTTPS)
    ▼
腾讯 iLink 服务器 (消息中转)
    │
    ▼
你的电脑 ── weixin-agent-sdk (消息轮询 + 收发)
    │  ACP 协议 (JSON-RPC over stdio)
    ▼
claude-pty-acp (PTY 驱动 Claude Code 进程)
    │
    ▼
Claude Code (继承你已有的模型配置)
```

- **消息经腾讯中转**，但上下文和记忆全部在本地硬盘
- **不需要 Anthropic 账号**，模型推理走你现有的 Claude Code 配置（支持 DeepSeek 等自定义后端）
- 桥接层基于微信官方 iLink API，不逆向、不封号

## 前置条件

- **Node.js** >= 22
- **Claude Code** >= 2.1.80（已配置好模型后端）
- **iPhone** + 微信 iOS 最新版（ClawBot 插件在「我 → 设置 → 插件」中启用）

## 快速开始

```bash
# 1. 克隆项目
git clone <repo-url> wechat-claude-bridge
cd wechat-claude-bridge

# 2. 一键初始化
chmod +x setup.sh && ./setup.sh

# 3. 扫码登录微信
npx weixin-acp login

# 4. 启动桥接
./start.sh
```

启动后在 iPhone 微信中找到 ClawBot 对话，发消息即可。

## 目录结构

```
├── bridge/                # 桥接适配器 (claude-pty-acp)
├── config/                # 配置文件
├── knowledge/             # 长期知识库（可选提交）
│   ├── daily/             #   按日期记录
│   ├── topics/            #   按话题笔记
│   ├── sessions/          #   会话归档
│   └── inbox/             #   待整理
├── memory/                # Claude Code 原生记忆（不提交）
├── private/               # 你的私人数据（不提交）
├── docs/                  # 设计文档
├── setup.sh               # 一键初始化
├── start.sh               # 启动桥接
└── README.md
```

## 隐私说明

| 数据 | 存储位置 | 谁可以访问 |
|---|---|---|
| 微信消息内容 | 腾讯 iLink 服务器中转 | 腾讯（技术上可访问） |
| AI 对话上下文 | 你本机 | 只有你 |
| 长期记忆/知识库 | 你本机 `memory/` `knowledge/` | 只有你 |
| 微信登录凭据 | 你本机 `private/` | 只有你 |

- `private/` 和 `memory/` 已加入 `.gitignore`，不会被提交
- 桥接服务仅绑定 127.0.0.1，不会暴露到公网
- 建议使用独立微信号运行 bot

## 常用微信指令

| 指令 | 效果 |
|---|---|
| 新会话 | 归档当前上下文，总结后开始新对话 |
| 记一下：xxx | 写入长期记忆 |
| 之前聊过的 xxx | 搜索记忆和归档 |

## 自定义模型后端

本项目通过 claude-pty-acp 驱动真实的 `claude` 进程，自动继承你 `~/.claude/settings.json` 中的模型配置。例如使用 DeepSeek：

```json
{
  "env": {
    "ANTHROPIC_BASE_URL": "https://api.deepseek.com/anthropic",
    "ANTHROPIC_AUTH_TOKEN": "sk-your-deepseek-key",
    "ANTHROPIC_MODEL": "deepseek-v4-pro"
  }
}
```

任何 Claude Code 支持的模型后端都可以。

## 致谢

- [wong2/weixin-agent-sdk](https://github.com/wong2/weixin-agent-sdk) — 微信 ACP 桥接框架
- [ClayCheung/claude-pty-acp](https://github.com/ClayCheung/claude-pty-acp) — PTY 驱动的 ACP 适配器
- 微信 ClawBot 团队 — 官方 iLink Bot API
