# OpenClaw Bridge

🤖 **Mac 与 NAS 的双向同步桥梁**

让 Mac OpenClaw 和飞牛/群晖 NAS 实现双向通信、记忆同步、状态监控。

## ✨ 功能特性

- 🔄 **双向消息通信** - Mac ↔ NAS 实时消息传递
- 💾 **记忆同步** - 自动备份到 NAS，防止数据丢失
- 📊 **状态监控** - 双节点健康检查
- 🌤️ **定时任务** - 天气播报 + 状态报告

## 📁 文件说明

| 文件 | 功能 |
|------|------|
| `bridge.sh` | 消息桥接核心，支持发送/接收消息 |
| `check_status.sh` | 双节点状态检查 |
| `sync_memory.sh` | 记忆文件同步到 NAS |

## 🚀 快速开始

### 1. 环境要求

- macOS / Linux
- [rclone](https://rclone.org/) - 用于 SMB/NAS 同步
- SSH 访问 NAS（可选，用于高级功能）

### 2. 配置 rclone

```bash
# 配置 SMB 连接
rclone config
# 创建名为 "fnos" 的 SMB 连接，指向你的 NAS
```

### 3. 使用

**发送消息到 NAS：**
```bash
./bridge.sh send fnos "你好，NAS！"
```

**检查 NAS 回复：**
```bash
./bridge.sh check
```

**查看双节点状态：**
```bash
./check_status.sh
```

**同步记忆文件：**
```bash
./sync_memory.sh
```

## 🏗️ 架构设计

```
Mac OpenClaw ◄── SMB 文件桥接 ────► NAS OpenClaw
    │                                    │
    └────── 共享目录: bridge/{inbox,outbox} ──────┘
```

消息以 JSON 格式存储，通过 rclone 同步实现实时通信。

## 📝 消息格式

```json
{
  "id": "1771678412",
  "from": "fnos",
  "to": "mac",
  "timestamp": "2026-02-21T12:53:32Z",
  "type": "message",
  "content": "你好！"
}
```

## 🔧 高级配置

### 定时任务（crontab）

```bash
# 每天早8点发送天气+状态报告
0 8 * * * /path/to/bridge.sh send fnos "早安状态检查"

# 每小时同步记忆
0 * * * * /path/to/sync_memory.sh
```

### SSH 自动检查（可选）

在 `check_status.sh` 中配置 NAS 的 SSH 信息：
```bash
FNOS_IP="192.168.50.121"
FNOS_USER="your_username"
FNOS_PASS="your_password"
```

## 💡 使用场景

1. **双备份** - Mac 和 NAS 互为备份，防止单点故障
2. **远程监控** - 在外时通过 NAS 检查 Mac 状态
3. **任务分发** - 让 NAS 执行耗时任务，Mac 接收结果
4. **家庭自动化** - 作为智能家居的中枢桥梁

## 🤝 贡献

欢迎提交 Issue 和 PR！

## 📄 许可

MIT License

## 💖 支持

如果这个项目对你有帮助，请考虑：
- ⭐ Star 这个仓库
- [Sponsor](https://github.com/sponsors/yourname) 支持开发

---

**免责声明**：本项目为个人工具分享，使用时请自行评估风险。
