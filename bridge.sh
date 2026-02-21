#!/bin/zsh
# OpenClaw Bridge - 双实例通信系统
# Mac ↔ 飞牛 OpenClaw 互相通信

BRIDGE_DIR="${OPENCLAW_BRIDGE:-$HOME/openclaw/bridge}"
RCLONE="${RCLONE:-$HOME/.local/bin/rclone}"
FNOS_BRIDGE="fnos:TimeMachine/openclaw-memory/openclaw/bridge"
NODE_ID="${OPENCLAW_NODE:-mac}"  # mac 或 fnos

# 确保本地桥接目录存在
mkdir -p "$BRIDGE_DIR/inbox"
mkdir -p "$BRIDGE_DIR/outbox"
mkdir -p "$BRIDGE_DIR/logs"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$NODE_ID] $*" | tee -a "$BRIDGE_DIR/logs/bridge.log"
}

# 发送消息到对方
send() {
    local target="${1:-fnos}"  # 默认发送到飞牛
    local msg="$2"
    local msg_id=$(date +%s%N | cut -c1-16)
    local file="$BRIDGE_DIR/outbox/${msg_id}_${NODE_ID}_to_${target}.json"
    
    cat > "$file" << EOF
{
  "id": "$msg_id",
  "from": "$NODE_ID",
  "to": "$target",
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "type": "message",
  "content": "$msg"
}
EOF
    
    log "📤 发送消息到 $target: $msg"
    
    # 同步到飞牛
    sync_outbox
}

# 同步本地发件箱到飞牛
sync_outbox() {
    if [[ "$NODE_ID" == "mac" ]]; then
        $RCLONE sync "$BRIDGE_DIR/outbox/" "$FNOS_BRIDGE/inbox/" 2>/dev/null
        log "🔄 发件箱已同步到飞牛"
    fi
}

# 从飞牛拉取对方的消息到本地收件箱
fetch_inbox() {
    if [[ "$NODE_ID" == "mac" ]]; then
        $RCLONE sync "$FNOS_BRIDGE/outbox/" "$BRIDGE_DIR/inbox/" 2>/dev/null
        log "📥 收件箱已从飞牛更新"
    fi
}

# 检查并处理新消息
check_messages() {
    fetch_inbox
    
    local new_msgs=($BRIDGE_DIR/inbox/*.json(N))
    
    if [[ ${#new_msgs} -eq 0 ]]; then
        return 0
    fi
    
    for msg_file in $BRIDGE_DIR/inbox/*.json; do
        [[ -f "$msg_file" ]] || continue
        
        local from=$(grep -o '"from": "[^"]*"' "$msg_file" | cut -d'"' -f4)
        local content=$(grep -o '"content": "[^"]*"' "$msg_file" | cut -d'"' -f4)
        
        log "📨 收到来自 $from 的消息: $content"
        
        # 处理消息（可以在这里添加自动响应逻辑）
        process_message "$from" "$content"
        
        # 移动到已处理
        mkdir -p "$BRIDGE_DIR/processed"
        mv "$msg_file" "$BRIDGE_DIR/processed/"
    done
}

# 处理收到的消息（自定义逻辑）
process_message() {
    local from="$1"
    local content="$2"
    
    # 示例：如果对方请求 debug，执行相应操作
    case "$content" in
        "status"|"状态")
            send "$from" "[$NODE_ID] 运行正常，时间: $(date)"
            ;;
        "debug"|"调试")
            send "$from" "[$NODE_ID] Debug模式已激活，正在收集系统信息..."
            ;;
        "sync"|"同步")
            sync_outbox
            fetch_inbox
            send "$from" "[$NODE_ID] 同步完成"
            ;;
    esac
}

# Debug 模式 - 收集系统信息并发送
debug_info() {
    local target="${1:-fnos}"
    local info_file="/tmp/${NODE_ID}_debug_$(date +%s).txt"
    
    {
        echo "=== $NODE_ID Debug Report ==="
        echo "时间: $(date)"
        echo "主机: $(hostname)"
        echo "用户: $(whoami)"
        echo "工作目录: $PWD"
        echo ""
        echo "=== OpenClaw 文件 ==="
        ls -la ~/openclaw/ 2>/dev/null | head -20
        echo ""
        echo "=== 进程 ==="
        ps aux | grep -i openclaw | head -5
        echo ""
        echo "=== 最近日志 ==="
        tail -20 "$BRIDGE_DIR/logs/bridge.log" 2>/dev/null
    } > "$info_file"
    
    # 作为附件发送（简化版：发送摘要）
    send "$target" "[$NODE_ID] Debug报告已生成，请查看 bridge/logs/"
    
    # 复制到桥接目录
    cp "$info_file" "$BRIDGE_DIR/logs/"
    sync_outbox
}

# 心跳检测 - 检查对方是否在线
heartbeat() {
    local last_seen_file="$BRIDGE_DIR/.last_seen_${NODE_ID}"
    date +%s > "$last_seen_file"
    
    if [[ "$NODE_ID" == "mac" ]]; then
        $RCLONE copy "$last_seen_file" "$FNOS_BRIDGE/" 2>/dev/null
    fi
    
    # 检查对方最后在线时间
    local peer="$([[ "$NODE_ID" == "mac" ]] && echo "fnos" || echo "mac")"
    local peer_file="$BRIDGE_DIR/.last_seen_$peer"
    
    if [[ -f "$peer_file" ]]; then
        local last_seen=$(cat "$peer_file")
        local now=$(date +%s)
        local diff=$((now - last_seen))
        
        if [[ $diff -lt 300 ]]; then
            log "💓 $peer 在线（${diff}秒前）"
        else
            log "⚠️ $peer 可能离线（${diff}秒前）"
        fi
    else
        log "❓ 未检测到 $peer 的心跳"
    fi
}

# 主命令入口
case "${1:-help}" in
    send)
        send "${2:-fnos}" "${3:-Hello from $NODE_ID}"
        ;;
    check)
        check_messages
        ;;
    debug)
        debug_info "${2:-fnos}"
        ;;
    heartbeat)
        heartbeat
        ;;
    sync)
        sync_outbox
        fetch_inbox
        log "🔄 手动同步完成"
        ;;
    status)
        log "📊 状态检查..."
        check_messages
        heartbeat
        ;;
    daemon)
        # 守护进程模式 - 持续运行
        log "🚀 Bridge 守护进程启动 (节点: $NODE_ID)"
        while true; do
            check_messages
            heartbeat
            sleep 30  # 每30秒检查一次
        done
        ;;
    *)
        echo "OpenClaw Bridge - 双实例通信系统"
        echo ""
        echo "用法: $0 [命令] [参数]"
        echo ""
        echo "命令:"
        echo "  send [目标] [消息]  - 发送消息到对方"
        echo "  check               - 检查新消息"
        echo "  debug [目标]        - 发送调试信息"
        echo "  heartbeat           - 发送心跳信号"
        echo "  sync                - 手动同步"
        echo "  status              - 检查状态和消息"
        echo "  daemon              - 启动守护进程（持续监听）"
        echo ""
        echo "环境变量:"
        echo "  OPENCLAW_NODE=mac|fnos  - 设置节点身份"
        echo ""
        echo "示例:"
        echo "  $0 send fnos \"Hello 飞牛!\""
        echo "  $0 check"
        echo "  OPENCLAW_NODE=fnos $0 daemon"
        ;;
esac
