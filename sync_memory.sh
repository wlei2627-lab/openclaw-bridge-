#!/bin/zsh
# OpenClaw 记忆同步脚本
# 用法: ./sync_memory.sh [push|pull|sync]

RCLONE="$HOME/.local/bin/rclone"
LOCAL_DIR="$HOME/openclaw"
REMOTE="fnos:openclaw-memory"

# 确保远程目录存在
$RCLONE mkdir "$REMOTE" 2>/dev/null

case "${1:-sync}" in
  push)
    echo "🔄 推送到飞牛..."
    $RCLONE sync "$LOCAL_DIR" "$REMOTE" --include="memory/**" --include="*.md" --exclude=".git/**" --exclude="canvas/**" --progress
    ;;
  pull)
    echo "📥 从飞牛拉取..."
    $RCLONE sync "$REMOTE" "$LOCAL_DIR" --progress
    ;;
  sync)
    echo "🔄 双向同步..."
    $RCLONE bisync "$LOCAL_DIR" "$REMOTE" --include="memory/**" --include="*.md" --exclude=".git/**" --exclude="canvas/**" --progress
    ;;
  *)
    echo "用法: $0 [push|pull|sync]"
    echo "  push  - Mac → 飞牛"
    echo "  pull  - 飞牛 → Mac"
    echo "  sync  - 双向同步 (默认)"
    exit 1
    ;;
esac

echo "✅ 完成！"
