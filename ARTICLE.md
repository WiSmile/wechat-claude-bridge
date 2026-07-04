# 把 Claude Code 装进微信：从零搭建个人 AI 助手

> 本文记录了我如何通过微信 ClawBot 官方插件，将本地 Claude Code 接入微信，实现在手机上随时随地与 AI 对话、存储长期记忆、控制电脑的全过程。完整代码已开源，可复用到你自己的项目。

## 背景

2026 年 3 月，腾讯在微信 iOS 端上线了 **ClawBot 插件**——这是微信历史上首次通过官方 API（iLink/智联协议）允许第三方 AI 接入个人微信。在此之前，所有微信机器人方案都是灰色地带的逆向工程。

与此同时，我一直在用本地的 **Claude Code**（配置了 DeepSeek 作为模型后端）处理日常事务。一个自然的想法出现了：

> 能不能在微信里直接跟我的 Claude Code 对话？

这样我就能在地铁上让家里的电脑跑脚本、随时记笔记到知识库、让 AI 帮我记住长期的事情——全部通过微信完成。

答案是：**可以，而且只需要一个下午。**

---

## 架构总览

```
iPhone 微信 (ClawBot 插件)
    │  iLink API (HTTPS)
    ▼
腾讯 iLink 服务器 (纯消息中转)
    │
    ▼
[你的电脑]
    ├── weixin-agent-sdk      ← 轮询微信消息、回复消息
    │   (ACP 协议: JSON-RPC over stdio)
    ├── claude-pty-acp        ← 驱动真实的 claude 进程
    │   (PTY 伪终端)
    └── Claude Code           ← 你已有的 AI 助手
        ├── 读写本地文件
        ├── 执行 Bash 命令
        ├── 网络搜索
        └── 推理 → DeepSeek API (或任何你配置的模型)
```

几个关键设计决策：

1. **不需要 Anthropic 账号**。推理走你现有的模型配置——我用的是 DeepSeek，你可以用任何 Claude Code 支持的后端。

2. **记忆和上下文本地存储**。微信消息经腾讯中转，但你的对话历史、长期记忆、知识库全在本机硬盘上，不对任何第三方暴露。

3. **用 PTY 驱动而非 SDK**。官方 `claude-agent-acp` 需要 Anthropic API key。社区方案 `claude-pty-acp` 通过伪终端驱动真实的 `claude` 进程，自动继承你已有的模型配置。

---

## 准备工作

### 你需要

| 条件 | 说明 |
|---|---|
| iPhone + 微信最新版 | ClawBot 目前仅限 iOS。路径：我 → 设置 → 插件 → 启用 ClawBot |
| Node.js >= 22 | JavaScript 运行时 |
| Claude Code >= 2.1.80 | 已配置好模型后端 |
| 一台保持开机的电脑 | 桥接服务需要持续运行 |

### 模型后端的配置

确保你的 `~/.claude/settings.json` 已经配好模型。以 DeepSeek 为例：

```json
{
  "env": {
    "ANTHROPIC_BASE_URL": "https://api.deepseek.com/anthropic",
    "ANTHROPIC_AUTH_TOKEN": "sk-your-api-key",
    "ANTHROPIC_MODEL": "deepseek-v4-pro"
  }
}
```

如果你用的是 Anthropic 官方 API 或其他兼容端点，配置方式相同，只需修改 `BASE_URL` 和 `AUTH_TOKEN`。

---

## 动手搭建

### 第 1 步：克隆项目

```bash
git clone <your-repo-url> wechat-claude-bridge
cd wechat-claude-bridge
```

### 第 2 步：一键初始化

```bash
chmod +x setup.sh
./setup.sh
```

脚本会自动完成：
- 检查 Node.js 和 Claude Code 版本
- 安装 npm 依赖
- 下载并安装 claude-pty-acp 桥接适配器
- 创建私人数据目录

### 第 3 步：扫码登录微信

```bash
npx weixin-acp login
```

终端显示二维码 → iPhone 微信扫码 → 确认授权。凭据保存在本地。

### 第 4 步：启动桥接

```bash
./start.sh
```

保持终端运行。打开 iPhone 微信，找到 **「微信 ClawBot」** 对话，发一条消息测试。

如果收到回复——恭喜，你的个人 AI 助手已经在线了。

---

## 它现在能做什么

因为背后是完整的 Claude Code，它拥有所有 Claude Code 的能力：

- **对话和问答**：自然语言交流
- **文件读写**：在你的工作目录下创建、编辑文件
- **执行命令**：运行脚本、安装软件、管理系统
- **网络搜索**：查找实时信息
- **长期记忆**：自动维护跨会话的关键信息

### 我设计的一些日常用法

| 微信指令 | 效果 |
|---|---|
| 「新会话」 | 总结当前对话 → 归档到 `knowledge/sessions/` → 清空窗口 |
| 「记一下：xxx」 | 写入长期记忆，永久保留 |
| 「之前聊过的 xxx」 | 搜索记忆和归档 |
| 「帮我把今天的聊天总结一下」 | 生成日记存入 `knowledge/daily/` |

### 和 ChatGPT 的关键区别

ChatGPT 每次开新对话都是"失忆"的。而有了长期记忆 + 本地文件系统，你的 AI 助手会：

- 记住你的偏好、习惯和重要事项
- 自动在不同话题间建立关联
- 所有积累都在你的硬盘上，不会因为服务下线而丢失

---

## 隐私和安全

这是很多人关心的问题。坦率地分析每个环节：

```
你的 iPhone ──(1)──▶ 微信服务器 ──(2)──▶ iLink 服务器 ──(3)──▶ 你的电脑 ──(4)──▶ AI 模型 API
```

| 环节 | 谁能看到内容 | 备注 |
|---|---|---|
| (1) 微信客户端到服务器 | 腾讯 | 微信本身的通信安全覆盖 |
| (2) iLink 消息中转 | 腾讯 | **文本消息明文传输**，腾讯作为中继技术上可访问 |
| (3) 你的电脑 | 只有你 | 桥接服务仅绑 127.0.0.1 |
| (4) AI 模型推理 | 模型提供商（如 DeepSeek） | 与直接使用 API 相同的隐私级别 |

### 实际建议

- 🟡 **不要通过微信跟 AI 聊密码、银行卡等极度敏感的信息**（这与微信本身的隐私边界一致）
- ✅ **用独立微信号跑 bot**，工作和生活分开
- ✅ **桥接服务只绑 127.0.0.1**（默认如此），绝对不要暴露到公网
- ✅ **`private/` 和 `memory/` 目录已加入 `.gitignore`**，不会被提交到 Git

---

## 项目结构

```
wechat-claude-bridge/
├── bridge/claude-pty-acp/   # ACP 桥接适配器
├── config/                  # 配置文件
├── knowledge/               # 你的知识库
│   ├── daily/               #   日记
│   ├── topics/              #   话题笔记
│   ├── sessions/            #   会话归档
│   └── inbox/               #   临时条目
├── memory/                  # AI 自动管理的记忆（不提交）
├── private/                 # 私人数据（不提交）
├── docs/                    # 设计文档和实施计划
│   └── superpowers/
│       ├── specs/           #   方案设计
│       └── plans/           #   实施计划
├── setup.sh                 # 一键初始化
└── start.sh                 # 启动桥接
```

---

## 常见问题

### Q: 为什么要用 claude-pty-acp 而不是官方的 ACP 适配器？

官方 `@agentclientprotocol/claude-agent-acp` 需要 Anthropic API key，且走 SDK 计费。`claude-pty-acp` 通过 PTY 驱动你本地的 `claude` 进程，自动继承你已有的模型配置（包括自定义后端），不需要额外账号。

### Q: 关闭终端就断了吗？

是的。你需要保持终端运行。可以考虑用 `tmux` 或 `screen` 让它在后台持续运行。

### Q: 安卓能用吗？

目前不能。ClawBot 插件仅限 iOS 微信。

### Q: 可以同时连多个 Claude Code 实例吗？

每个 ClawBot 账号只能连一个桥接实例。如果需要多个工作空间（比如工作和生活分开），可以建两个独立目录，各自运行。

### Q: 会被封号吗？

ClawBot 是微信官方功能，使用的是合法开放的 iLink API。不像之前的逆向方案有封号风险。但建议使用独立微信号，避免主号被 AI 消息干扰。

### Q: 语音和图片支持吗？

支持。微信 ClawBot 可以接收语音（自动转文字）、图片、文件。AI 也可以通过 `wechat_send_file` 发送文件回微信。

---

## 致谢

- [wong2/weixin-agent-sdk](https://github.com/wong2/weixin-agent-sdk)（1.2k stars）— 微信 ACP 桥接框架
- [ClayCheung/claude-pty-acp](https://github.com/ClayCheung/claude-pty-acp) — PTY 驱动的 ACP 适配器
- 微信 ClawBot 团队 — 官方 iLink Bot API

---

## 链接

- 项目仓库：`<your-repo-url>`
- 设计文档：`docs/superpowers/specs/2026-07-03-wechat-claude-code-bridge-design.md`
- 实施计划：`docs/superpowers/plans/2026-07-03-wechat-claude-bridge-plan.md`

---

*最后更新：2026-07-04*
