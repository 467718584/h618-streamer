#!/bin/bash
#==========================================
# 网络配置脚本 - H618 FFPlay视频拉流系统
# 作者: Project Platform
# 功能: 首次启动自动配置静态IP
#==========================================

set -e

# 配置参数
NETWORK="192.168.16"
GATEWAY="192.168.16.1"
IP_RANGE_START=100
IP_RANGE_END=180
INTERFACE="eth0"
CONFIG_FILE="/etc/network/interfaces.d/streamer"

# 日志函数
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a /home/pi/streamer/logs/network.log
}

# 随机生成IP地址
generate_ip() {
    local ip
    while true; do
        local num=$((RANDOM % ($IP_RANGE_END - $IP_RANGE_START + 1) + $IP_RANGE_START))
        ip="${NETWORK}.${num}"
        
        # 检测IP冲突 (使用arping)
        if ! arping -I "$INTERFACE" -c 2 -w 3 "$ip" 2>/dev/null | grep -q "_reply"; then
            echo "$ip"
            return 0
        fi
        
        log "IP $ip 冲突，尝试下一个..."
    done
}

# 配置静态IP
setup_static_ip() {
    local ip=$1
    
    log "配置静态IP: $ip"
    
    # 备份原配置
    if [ -f "$CONFIG_FILE" ]; then
        cp "$CONFIG_FILE" "${CONFIG_FILE}.bak"
    fi
    
    # 写入新配置
    cat > "$CONFIG_FILE" << EOF
auto $INTERFACE
iface $INTERFACE inet static
    address $ip
    netmask 255.255.255.0
    gateway $GATEWAY
EOF

    log "网络配置已写入: $CONFIG_FILE"
}

# 重启网络
restart_network() {
    log "重启网络服务..."
    
    # 关闭当前接口
    ip link set "$INTERFACE" down 2>/dev/null || true
    sleep 1
    
    # 重新启动
    ip link set "$INTERFACE" up 2>/dev/null || true
    sleep 2
    
    # 尝试使用dhcpcd或ifup
    if command -v dhcpcd &> /dev/null; then
        dhcpcd -k "$INTERFACE" 2>/dev/null || true
    fi
    
    ifup "$INTERFACE" 2>/dev/null || ip addr replace "$ip/24" dev "$INTERFACE" 2>/dev/null || true
    
    sleep 2
    log "网络已重启，当前IP: $(ip -4 addr show $INTERFACE | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -1)"
}

# 主函数
main() {
    log "========== 网络配置开始 =========="
    
    # 检查是否已配置
    if [ -f "$CONFIG_FILE" ]; then
        CONFIGURED_IP=$(grep "address" "$CONFIG_FILE" | awk '{print $2}')
        if [ -n "$CONFIGURED_IP" ]; then
            log "已存在IP配置: $CONFIGURED_IP，跳过配置"
            exit 0
        fi
    fi
    
    # 生成随机IP
    NEW_IP=$(generate_ip)
    log "生成的IP地址: $NEW_IP"
    
    # 配置静态IP
    setup_static_ip "$NEW_IP"
    
    # 重启网络
    restart_network
    
    log "========== 网络配置完成 =========="
}

# 执行主函数
main "$@"
