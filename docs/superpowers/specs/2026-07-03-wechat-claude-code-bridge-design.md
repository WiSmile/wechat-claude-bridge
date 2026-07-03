# 微信 ClawBot ↔ Claude Code 桥接方案设计

## 概述

通过微信官方 ClawBot 插件，将 iPhone 微信连接至本地 Claude Code，实现：
- 微信中与 Claude Code 对话
- 本地文件系统存储长期记忆
- 长期对话中维持上下文

## 架构

```
iPhone 微信 (ClawBot 插件)
    │  iLink API (HTTPS, 消息经腾讯中转)
    ▼
iLink 服务器 (ilinkai.weixin.qq.com)
    │
    ▼
本机桥接层 (weixin-agent-sdk + claude-agent-acp)
    │  ACP 协议 (JSON-RPC over stdio)
    ▼
Claude Code (本地)
    ├── 读写工作空间文件
    ├── 执行 Bash 命令
    └── 推理请求 → 已配置的模型后端 (DeepSeek 等)
```

- 消息经腾讯中转（非 E2EE），但上下文、记忆、文件全部在本机
- 桥接层和 Claude Code 均在本机运行
- 记忆数据不离开本地硬盘
- 桥接层不要求 Anthropic 账号，推理走 Claude Code 现有模型配置

## 工作空间结构

```
vince_wechat_bot/
├── config/
│   └── wechat-channel.json      # 桥接配置
├── memory/                        # Claude Code 原生 memory
│   ├── MEMORY.md
│   └── *.md
├── knowledge/                     # 自建长期知识库
│   ├── daily/                     # 按日期记录
│   ├── topics/                    # 按话题笔记
│   ├── sessions/                  # 会话归档
│   └── inbox/                     # 待整理条目
├── logs/                          # 运行日志 (gitignore)
└── docs/
    └── superpowers/
        └── specs/
```

## 桥接方案

使用 **wong2/weixin-agent-sdk** (1.2k stars, MIT) + `@zed-industries/claude-agent-acp`。

选择理由：
- 社区最大，基于 ACP 开放协议
- 轻量，核心逻辑不复杂，可自行维护
- 支持多 Agent 切换（未来可扩展）

### 启动流程

```bash
# 1. 安装依赖
npm install weixin-agent-sdk @zed-industries/claude-agent-acp

# 2. 扫码登录 (首次)
npx weixin-acp login

# 3. 启动桥接
npx weixin-acp start -- claude-agent-acp
```

## 会话管理

### 问题
单一流式对话（vs ChatGPT 多段短对话），废弃信息堆积，上下文污染。

### 方案：会话分层 + 显式归档

| 你在微信说 | 效果 |
|---|---|
| 正常聊天 | 上下文自然累积 |
| **"新会话"** | 总结当前上下文 → 写入 `knowledge/sessions/` → 清空窗口 |
| **"记一下：xxx"** | 写入 `memory/`，跨会话永久保留 |
| **"之前聊过的 xxx"** | 搜索 `memory/` 和 `knowledge/sessions/` |

三层记忆：
1. **活跃上下文** — 当前对话窗口
2. **memory/** — Claude Code 原生机制，自动维护关键事实
3. **knowledge/sessions/** — 会话归档，手动触发，可回溯

## 记忆系统 (混合模式)

- **短期层**: Claude Code 原生 `memory/` 机制，自动管理
- **长期层**: `knowledge/` 目录，结构化为 daily/topics/sessions/inbox
- 具体记忆规则后续在微信对话中迭代，不在本次实现

## 多工作空间 (未来)

女友用独立工作空间，目录隔离，各自维护独立的 memory/ 和 knowledge/。

## 隐私边界

- 腾讯作为中继可访问明文文本消息
- 本地文件（记忆、知识库）不对腾讯暴露
- 桥接服务仅绑 127.0.0.1
- 建议使用独立微信号

## 前置条件

- iPhone + 微信 iOS 最新版（ClawBot 插件已启用）
- Claude Code >= 2.1.80
- Node.js >= 20
