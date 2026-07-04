# Vince 的微信 Claude Code 桥接

通过微信 ClawBot 插件连接本地 Claude Code (DeepSeek)，实现微信中与 AI 对话，支持长期记忆。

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
cd bridge/claude-pty-acp && npm install && cd ../..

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
