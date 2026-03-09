#!/bin/bash
#==========================================
# 拉流监控守护进程
# 作者: Project Platform
# 功能: 监控FFPlay状态，自动恢复拉流
#==========================================

# 配置参数
CHECK_INTERVAL=5          # 检查间隔(秒)
MAX_RESTART=20             # 最大连续重启次数
GATEWAY="192.168.16.1"    # 网关地址
LOG_FILE="/home/pi/streamer/logs/monitor.log"

# 日志函数
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# 检查网络连通性
check_network() {
    if ping -c 1 -W 2 "$GATEWAY" &> /dev/null; then
        return 0
    else
        log "网络不可达: $GATEWAY"
        return 1
    fi
}

# 检查FFPlay进程状态
check_ffplay() {
    if pgrep -x "ffplay" &> /dev/null; then
        return 0
    else
        log "FFPlay进程不存在"
        return 1
    fi
}

# 检查视频流是否正常(通过ffprobe)
check_stream() {
    local stream_url="${1:-rtsp://192.168.16.200:8554/stream}"
    
    if ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of csv=p=0 "$stream_url" &> /dev/null; then
        return 0
    else
        log "视频流异常"
        return 1
    fi
}

# 重启拉流程序
restart_streamer() {
    log "尝试重启拉流程序..."
    
    # 杀掉现有的ffplay
    pkill -9 ffplay 2>/dev/null || true
    sleep 1
    
    # 启动拉流脚本
    cd /home/pi/streamer/scripts
    nohup ./stream-player.sh > /dev/null 2>&1 &
    
    log "拉流程序已重启"
}

# 主监控循环
main() {
    log "========== 监控守护进程启动 =========="
    
    restart_count=0
    
    while true; do
        # 检查网络
        if ! check_network; then
            log "网络检查失败"
        fi
        
        # 检查FFPlay进程
        if ! check_ffplay; then
            log "检测到FFPlay未运行，准备重启..."
            restart_streamer
            restart_count=$((restart_count + 1))
            
            if [ $restart_count -gt $MAX_RESTART ]; then
                log "连续重启次数过多($restart_count)，等待更长时间..."
                sleep 60
                restart_count=0
            fi
        else
            # 重置计数
            if [ $restart_count -gt 0 ]; then
                log "FFPlay运行正常，重置计数"
                restart_count=0
            fi
        fi
        
        # 等待下一次检查
        sleep $CHECK_INTERVAL
    done
}

# 执行主函数
main "$@"
