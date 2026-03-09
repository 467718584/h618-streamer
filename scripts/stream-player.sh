#!/bin/bash
#==========================================
# FFPlay视频拉流主程序
# 作者: Project Platform
# 功能: 拉取内网RTSP视频流并播放
#==========================================

# 配置参数
STREAM_URL="${STREAM_URL:-rtsp://192.168.16.200:8554/stream}"
LOG_FILE="/home/pi/streamer/logs/streamer.log"
ERROR_IMAGE="/home/pi/streamer/assets/error.png"
MAX_RETRY=10

# 日志函数
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# 播放视频流
play_stream() {
    log "开始拉流: $STREAM_URL"
    
    # FFPlay播放参数说明:
    # -nodisp      : 不显示视频窗口(仅音频输出或后台运行)
    # -autoexit    : 播放完毕后自动退出
    # -v quiet     : 静默模式，减少日志输出
    # -fflags nobuffer : 减少缓冲，降低延迟
    # -flags low_delay : 低延迟模式
    # -an          : 无音频(根据需求)
    
    ffplay -nodisp -autoexit -v error \
        -fflags nobuffer -flags low_delay \
        -an \
        "$STREAM_URL" 2>&1
    
    return $?
}

# 显示错误图片(需安装fbi)
show_error_image() {
    if command -v fbi &> /dev/null && [ -f "$ERROR_IMAGE" ]; then
        log "显示错误提示图片..."
        fbi -T 1 -noverbose -a "$ERROR_IMAGE" &
    fi
}

# 清理残留进程
cleanup() {
    log "清理残留的ffplay进程..."
    pkill -9 ffplay 2>/dev/null || true
}

# 主循环
main() {
    log "========== FFPlay拉流程序启动 =========="
    log "目标流地址: $STREAM_URL"
    
    retry_count=0
    
    while true; do
        # 清理旧进程
        cleanup
        
        # 播放视频流
        play_stream
        exit_code=$?
        
        log "FFPlay退出，退出码: $exit_code"
        
        # 显示错误状态
        show_error_image
        
        # 计算重试间隔(指数退避)
        retry_count=$((retry_count + 1))
        if [ $retry_count -gt $MAX_RETRY ]; then
            retry_count=$MAX_RETRY
        fi
        
        sleep_time=$((retry_count * 2))  # 2, 4, 6, ... 20秒
        log "${sleep_time}秒后重试拉流..."
        sleep "$sleep_time"
        
        log "重新启动拉流..."
    done
}

# trap信号处理
trap cleanup EXIT INT TERM

# 执行主函数
main "$@"
