#!/bin/zsh
# OpenClaw 双节点状态检查脚本
# Mac + 飞牛状态检查

FNOS_IP="192.168.50.121"
FNOS_USER="two"
FNOS_PASS="1254"

echo "=== OpenClaw 双节点状态检查 ==="
echo "时间: $(date)"
echo ""

# 1. Mac 状态
echo "🖥️  Mac OpenClaw 状态:"
echo "------------------------"
MAC_PID=$(ps aux | grep "openclaw-cn" | grep -v grep | awk '{print $2}' | head -1)
if [ -n "$MAC_PID" ]; then
    echo "✅ 进程运行中 (PID: $MAC_PID)"
else
    echo "❌ 进程未运行"
fi

# 检查 Mac bridge 消息
MAC_MSGS=$(ls ~/openclaw/bridge/outbox/*.json 2>/dev/null | wc -l)
echo "📤 待发消息: $MAC_MSGS 条"

# 查看最新消息
if [ "$MAC_MSGS" -gt 0 ]; then
    LATEST=$(ls -t ~/openclaw/bridge/outbox/*.json 2>/dev/null | head -1)
    if [ -f "$LATEST" ]; then
        MSG=$(grep -o '"content": "[^"]*"' "$LATEST" | cut -d'"' -f4)
        echo "💬 最新消息: $MSG"
    fi
fi
echo ""

# 2. 飞牛状态
echo "🖥️  飞牛 OpenClaw 状态:"
echo "------------------------"

# SSH 检查飞牛状态
FNOS_CHECK=$(expect -c "
spawn ssh -o ConnectTimeout=5 -o StrictHostKeyChecking=no $FNOS_USER@$FNOS_IP \"ps aux | grep openclaw | grep -v grep; echo '---'; cat /tmp/bridge.log 2>/dev/null | tail -3\"
expect \"password:\" { send \"$FNOS_PASS\r\" }
expect eof
" 2>/dev/null)

if echo "$FNOS_CHECK" | grep -q "openclaw-cn"; then
    echo "✅ 进程运行中"
else
    echo "❌ 进程未运行"
fi

# 检查 SMB 消息
FNOS_MSGS=$(~/.local/bin/rclone ls "fnos:TimeMachine/openclaw-memory/openclaw/bridge/outbox" 2>/dev/null | wc -l)
echo "📤 待发消息: $FNOS_MSGS 条"

# 查看飞牛最新消息
if [ "$FNOS_MSGS" -gt 0 ]; then
    LATEST_FNOS=$(~/.local/bin/rclone ls "fnos:TimeMachine/openclaw-memory/openclaw/bridge/outbox" 2>/dev/null | tail -1 | awk '{print $2}')
    if [ -n "$LATEST_FNOS" ]; then
        MSG_CONTENT=$(~/.local/bin/rclone cat "fnos:TimeMachine/openclaw-memory/openclaw/bridge/outbox/$LATEST_FNOS" 2>/dev/null | grep -o '"content": "[^"]*"' | cut -d'"' -f4)
        echo "💬 最新消息: $MSG_CONTENT"
    fi
fi
echo ""

# 3. 总体状态
echo "📊 总体状态:"
echo "------------------------"
if [ -n "$MAC_PID" ] && [ "$FNOS_MSGS" -ge 0 ]; then
    echo "✅ 双节点运行正常"
elif [ -n "$MAC_PID" ]; then
    echo "⚠️  Mac 正常，飞牛可能离线"
else
    echo "❌ 检测到异常，请检查"
fi

echo ""
echo "=== 检查完成 ==="
