# 全志H618 FFPlay视频拉流系统

<p align="center">
  <img src="https://img.shields.io/badge/Platform-H618-orange?style=for-the-badge" alt="Platform">
  <img src="https://img.shields.io/badge/OS-Armbian-blue?style=for-the-badge" alt="OS">
  <img src="https://img.shields.io/badge/Language-Bash-green?style=for-the-badge" alt="Language">
  <img src="https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge" alt="License">
</p>

> 基于全志H618芯片 + Armbian系统的FFPlay视频拉流解决方案

## 项目简介

本项目是为全志H618开发板量身定制的视频拉流解决方案，基于Armbian 24.11.0系统，通过FFPlay实现内网RTSP视频流的自动拉取与播放。项目包含完整的网络配置、自动重连机制、TF卡热插拔更新等功能，适用于视频监控、广告推送、展厅展示等场景。

## 功能特性

| 功能 | 描述 |
|------|------|
| 🎯 开机自动配置IP | 首次启动自动配置静态IP（192.168.16.100-180随机） |
| 🔒 IP冲突检测 | 自动检测局域网IP冲突，冲突时重新分配 |
| 📺 自动拉流 | 开机自动启动FFPlay拉取RTSP视频流 |
| 🔄 自动恢复 | 拉流中断时自动检测并恢复播放 |
| 💾 TF卡更新 | 热插拔TF卡自动更新程序，无需人工操作 |
| ⚡ 开机优化 | 优化开机Logo，加快启动速度 |
| 📡 无音频输出 | 按需求只播放视频，不输出音频 |

## 系统架构

```
┌─────────────────────────────────────────────────────────┐
│                    H618 开发板                           │
│  ┌─────────────┐    ┌─────────────┐    ┌────────────┐ │
│  │  Armbian    │───▶│  FFPlay     │───▶│   HDMI     │ │
│  │  24.11.0    │    │  视频拉流   │    │   输出     │ │
│  └─────────────┘    └──────┬──────┘    └────────────┘ │
│                            │                           │
│  ┌─────────────┐    ┌──────▼──────┐                  │
│  │  网络配置    │    │  监控守护   │                  │
│  │  (IP设置)    │    │  (自动恢复) │                  │
│  └─────────────┘    └─────────────┘                  │
│                                                         │
│  ┌─────────────┐    ┌─────────────┐                  │
│  │  开机Logo   │    │  TF卡更新   │                  │
│  │  (优化)     │    │  (热插拔)   │                  │
│  └─────────────┘    └─────────────┘                  │
└─────────────────────────────────────────────────────────┘
```

## 快速开始

### 环境要求

- 硬件：全志H618开发板
- 系统：Armbian 24.11.0 (Debian/Ubuntu系)
- 依赖：ffmpeg/ffplay, arping, bash

### 安装步骤

#### 1. 烧录Armbian系统

```bash
# 下载Armbian镜像
wget https://www.armbian.com/h618/

# 使用BalenaEtcher烧录到TF卡
```

#### 2. 配置网络（首次启动）

```bash
# SSH登录开发板
ssh root@192.168.16.100  # 或通过串口

# 克隆项目
git clone https://github.com/your-repo/h618-streamer.git /home/pi/streamer

# 设置执行权限
chmod +x /home/pi/streamer/scripts/*.sh
```

#### 3. 配置开机启动

```bash
# 方法1: 使用systemd服务（推荐）
sudo cp /home/pi/streamer/systemd/* /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable streamer-network
sudo systemctl enable streamer-player
sudo systemctl enable streamer-monitor

# 方法2: 添加到rc.local
echo "/home/pi/streamer/scripts/network-setup.sh" >> /etc/rc.local
echo "/home/pi/streamer/scripts/stream-player.sh &" >> /etc/rc.local
```

#### 4. 配置视频流地址

```bash
# 编辑配置文件
nano /home/pi/streamer/config.conf

# 修改流地址
STREAM_URL="rtsp://你的摄像头IP:8554/stream"
```

### 验证运行

```bash
# 手动启动
/home/pi/streamer/scripts/network-setup.sh  # 配置网络
/home/pi/streamer/scripts/stream-player.sh &  # 启动拉流

# 查看日志
tail -f /home/pi/streamer/logs/streamer.log
tail -f /home/pi/streamer/logs/monitor.log
```

## 脚本说明

### network-setup.sh

网络配置脚本，负责首次启动时配置静态IP。

```bash
# 功能：
# 1. 检测当前IP配置状态
# 2. 随机生成IP (192.168.16.100-180)
# 3. 使用arping检测IP冲突
# 4. 配置静态IP和网关
# 5. 重启网络服务

# 使用
sudo ./network-setup.sh
```

### stream-player.sh

视频拉流主程序，使用FFPlay拉取RTSP视频流。

```bash
# 功能：
# 1. 拉取RTSP视频流
# 2. 无音频输出 (-an参数)
# 3. 低延迟模式
# 4. 异常退出自动重连

# 使用
./stream-player.sh
# 或指定流地址
STREAM_URL="rtsp://192.168.1.100:8554/stream" ./stream-player.sh
```

### monitor.sh

监控守护进程，实时监控拉流状态。

```bash
# 功能：
# 1. 每5秒检查FFPlay进程状态
# 2. 检测网络连通性
# 3. 拉流异常时自动重启
# 4. 连续异常时延长重试间隔

# 使用
nohup ./monitor.sh > /dev/null 2>&1 &
```

### auto-update.sh

TF卡自动更新脚本，监听热插拔事件。

```bash
# 功能：
# 1. 监听TF卡插入事件
# 2. 检测update目录
# 3. 自动复制更新文件
# 4. 重启服务生效

# 使用
# 1. 在TF卡根目录创建update文件夹
# 2. 放入更新文件
# 3. 插入开发板
# 4. 系统自动更新
```

## 配置文件说明

```bash
# /home/pi/streamer/config.conf

# 网络配置
NETWORK="192.168.16"        # 网段
GATEWAY="192.168.16.1"      # 网关
IP_RANGE_START=100          # IP范围起始
IP_RANGE_END=180            # IP范围结束
INTERFACE="eth0"            # 网络接口

# 视频流配置
STREAM_URL="rtsp://192.168.16.200:8554/stream"

# 监控配置
CHECK_INTERVAL=5            # 检查间隔(秒)
MAX_RESTART=20              # 最大连续重启次数
```

## 目录结构

```
h618-streamer/
├── docs/
│   ├── 技术方案.md          # 完整技术方案
│   └── 方案.md              # 简化版方案
├── scripts/
│   ├── network-setup.sh    # 网络配置脚本
│   ├── stream-player.sh    # 视频拉流脚本
│   ├── monitor.sh          # 监控守护进程
│   └── auto-update.sh      # TF卡自动更新
├── systemd/
│   ├── streamer-network.service
│   ├── streamer-player.service
│   └── streamer-monitor.service
├── config.conf              # 配置文件
├── README.md                # 说明文档
└── .gitignore
```

## 故障排查

### 常见问题

#### 1. 无法连接SSH

```bash
# 检查网络
ip addr show eth0

# 手动配置IP
ip addr add 192.168.16.150/24 dev eth0
ip route add default via 192.168.16.1
```

#### 2. FFPlay拉流失败

```bash
# 测试RTSP流
ffplay -nodisp rtsp://192.168.16.200:8554/stream

# 检查防火墙
sudo iptables -L

# 检查端口
netstat -tulpn | grep 8554
```

#### 3. 视频卡顿

```bash
# 使用硬件解码
ffplay -hwaccel auto -vcodec h264 -nodisp rtsp://...

# 调整缓冲
ffplay -buffersize 2000 rtsp://...
```

#### 4. IP冲突

```bash
# 手动运行网络配置
/home/pi/streamer/scripts/network-setup.sh

# 查看IP分配日志
cat /home/pi/streamer/logs/network.log
```

### 查看日志

```bash
# 实时查看所有日志
tail -f /home/pi/streamer/logs/*.log

# 网络日志
cat /home/pi/streamer/logs/network.log

# 拉流日志
cat /home/pi/streamer/logs/streamer.log

# 监控日志
cat /home/pi/streamer/logs/monitor.log
```

### 检查进程

```bash
# 查看FFPlay进程
ps aux | grep ffplay

# 查看所有相关进程
ps aux | grep -E "(stream|monitor|ffplay)"

# 查看系统资源
top -p $(pgrep -f "stream|ffplay")
```

## 性能优化

### 1. 开机速度优化

```bash
# 禁用不必要的服务
systemctl disable bluetooth
systemctl disable wifi
systemctl disable ssh  # 如已启用sshd

# 精简启动项
systemctl mask systemd-journald
```

### 2. 视频播放优化

```bash
# 使用硬件解码
ffplay -vcodec h264_v4l2m2m -nodisp rtsp://...

# 低延迟参数
ffplay -fflags nobuffer -flags low_delay -framedrop rtsp://...
```

### 3. 网络优化

```bash
# 设置静态ARP
arp -s 192.168.16.1 xx:xx:xx:xx:xx:xx

# 优化网络缓冲区
sysctl -w net.core.rmem_max=16777216
sysctl -w net.core.wmem_max=16777216
```

## 开发指南

### 添加新功能

1. 在 `scripts/` 目录创建新脚本
2. 在 `config.conf` 添加配置项
3. 在 `README.md` 文档中说明
4. 提交PR到GitHub

### 调试技巧

```bash
# 启用调试模式
set -x  # 在脚本开头

# 输出详细日志
exec > >(tee -a /tmp/debug.log) 2>&1

# 使用strace调试
strace -f -o /tmp/ffplay.strace ffplay ...
```

## 技术支持

- 📧 邮件: support@example.com
- 💬 讨论: https://github.com/your-repo/h618-streamer/discussions
- 🐛 问题: https://github.com/your-repo/h618-streamer/issues
- 📖 文档: https://github.com/your-repo/h618-streamer/wiki

## 许可证

本项目基于 MIT 许可证开源。

```
MIT License

Copyright (c) 2026 Project Platform

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## 更新日志

### v1.0.0 (2026-03-09)

- ✅ 首次发布
- ✅ 网络自动配置
- ✅ FFPlay拉流
- ✅ 自动恢复机制
- ✅ TF卡热插拔更新

---

<p align="center">Made with ❤️ for H618</p>
