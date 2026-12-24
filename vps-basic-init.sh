#!/usr/bin/env bash
# 海外 Linux VPS 新机基础安全与网络初始化脚本 (Debian / Ubuntu)
# 在线自定义生成版本: https://tiaovps.com/init
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "请使用 root 权限运行本脚本（sudo bash vps-basic-init.sh）"
  exit 1
fi

echo "[1/6] 更新软件索引并安装基础工具..."
apt-get update -y && apt-get install -y curl wget vim ufw fail2ban

echo "[2/6] 设置系统时区为 Asia/Shanghai..."
timedatectl set-timezone Asia/Shanghai || ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime

echo "[3/6] 启用内核 TCP BBR 拥塞控制..."
grep -q "net.core.default_qdisc=fq" /etc/sysctl.conf || echo "net.core.default_qdisc=fq" >> /etc/sysctl.conf
grep -q "net.ipv4.tcp_congestion_control=bbr" /etc/sysctl.conf || echo "net.ipv4.tcp_congestion_control=bbr" >> /etc/sysctl.conf
sysctl -p >/dev/null

echo "[4/6] 检查并创建 2GB Swap（适合 1G/2G 小内存 VPS）..."
if ! swapon --show | grep -q "/swapfile"; then
  fallocate -l 2G /swapfile || dd if=/dev/zero of=/swapfile bs=1M count=2048
  chmod 600 /swapfile
  mkswap /swapfile >/dev/null
  swapon /swapfile
  grep -q "/swapfile" /etc/fstab || echo "/swapfile none swap sw 0 0" >> /etc/fstab
fi

echo "[5/6] 配置 UFW 防火墙（默认放行 SSH/80/443）..."
ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

echo "[6/6] 启动 Fail2ban 防 SSH 爆破..."
systemctl enable --now fail2ban

echo "✅ 基础初始化完成！当前 BBR 状态：$(sysctl -n net.ipv4.tcp_congestion_control)"
