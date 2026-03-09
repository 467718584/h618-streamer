#!/bin/bash
#==========================================
# TF卡自动更新脚本
# 作者: Project Platform
# 功能: 检测TF卡插入并自动更新程序
#==========================================

# 配置参数
UPDATE_DIR="/home/pi/update"
SCRIPTS_DIR="/home/pi/streamer/scripts"
ASSETS_DIR="/home/pi/streamer/assets"
LOG_FILE="/home/pi/streamer/logs/update.log"
DEVICE="/dev/mmcblk1"

# 日志函数
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# 等待设备
wait_for_device() {
    local count=0
    while [ ! -b "$DEVICE" ] && [ $count -lt 30 ]; do
        sleep 1
        count=$((count + 1))
    done
    
    if [ ! -b "$DEVICE" ]; then
        log "设备 $DEVICE 未找到"
        return 1
    fi
    
    return 0
}

# 挂载TF卡
mount_tfcard() {
    local mount_point="/mnt/tfcard"
    
    # 创建挂载点
    mkdir -p "$mount_point"
    
    # 挂载
    mount "$DEVICE" "$mount_point" 2>/dev/null || mount "${DEVICE}p1" "$mount_point" 2>/dev/null
    
    if [ $? -ne 0 ]; then
        log "挂载失败"
        return 1
    fi
    
    log "TF卡已挂载到 $mount_point"
    echo "$mount_point"
}

# 卸载TF卡
umount_tfcard() {
    umount /mnt/tfcard 2>/dev/null || true
    log "TF卡已卸载"
}

# 检查更新
check_update() {
    local mount_point=$1
    local update_file="$mount_point/update/version.txt"
    
    if [ -f "$update_file" ]; then
        local new_version=$(cat "$update_file")
        log "发现新版本: $new_version"
        
        # 检查update目录
        if [ -d "$mount_point/update" ]; then
            return 0
        fi
    fi
    
    return 1
}

# 执行更新
do_update() {
    local mount_point=$1
    local update_src="$mount_point/update"
    local update_dest="/home/pi/streamer/update_new"
    
    log "开始执行更新..."
    
    # 备份当前版本
    if [ -d "$SCRIPTS_DIR" ]; then
        cp -r "$SCRIPTS_DIR" "/home/pi/streamer/scripts_backup"
    fi
    
    # 复制新版本
    mkdir -p "$update_dest"
    cp -r "$update_src/"* "$update_dest/"
    
    # 替换旧版本
    rm -rf "$SCRIPTS_DIR"/*
    cp -r "$update_dest/"* "$SCRIPTS_DIR/"
    
    # 设置执行权限
    chmod +x "$SCRIPTS_DIR"/*.sh
    
    log "更新完成"
    
    # 重启相关服务
    log "重启拉流服务..."
    pkill -9 ffplay 2>/dev/null || true
    cd "$SCRIPTS_DIR"
    nohup ./stream-player.sh > /dev/null 2>&1 &
    
    nohup ./monitor.sh > /dev/null 2>&1 &
}

# 主函数
main() {
    log "========== TF卡自动更新服务启动 =========="
    
    while true; do
        # 等待TF卡插入
        log "等待TF卡插入..."
        
        if wait_for_device; then
            # 挂载TF卡
            MOUNT_POINT=$(mount_tfcard)
            
            if [ -n "$MOUNT_POINT" ]; then
                # 检查更新
                if check_update "$MOUNT_POINT"; then
                    do_update "$MOUNT_POINT"
                else
                    log "未发现有效更新文件"
                fi
                
                # 卸载TF卡
                umount_tfcard
            fi
        fi
        
        # 等待下次检测
        sleep 10
    done
}

# 执行主函数
main "$@"
