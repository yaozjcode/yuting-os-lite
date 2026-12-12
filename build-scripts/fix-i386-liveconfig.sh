#!/bin/bash
# 32位彻底修复：装 live-config（自动用户/自动登录，64位有32位缺），重建initrd，改配置
C=/home/deepin1/chroot-lite-i386
TREE=/home/deepin1/repack/lite-isotree-i386
LOG=/home/deepin1/fix-i386-liveconfig.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }
CH(){ SU chroot "$C" "$@"; }

echo "=== [$(date +%T)] 1) live-config 候选包探测 ==="
CH apt-cache policy live-config live-config-systemd 2>&1 | grep -E 'live-config|候选|Candidate' | head -12

echo "=== [$(date +%T)] 2) 安装 live-config ==="
CH bash -c "DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends live-config live-config-systemd" 2>&1 | tail -20
echo "install_rc=${PIPESTATUS[0]}"

echo "=== [$(date +%T)] 3) 重建 initrd（含 live-config hook） ==="
CH bash -c "update-initramfs -u -k 6.1.0-58-686-pae" 2>&1 | tail -8
echo "initramfs_rc=${PIPESTATUS[0]}"

echo "=== [$(date +%T)] 4) 配置 live-config 自动登录 user ==="
# live-config 默认用户 user/密码 live，自动登录
SU bash -c "cat > '$C/etc/live/config.conf' <<'EOF'
LIVE_USERNAME=user
LIVE_PASSWORD=live
LIVE_LOGIN=true
EOF"
cat "$C/etc/live/config.conf" 2>/dev/null
# lightdm 自动登录指向 user
SU bash -c "cat > '$C/etc/lightdm/lightdm.conf.d/99-yuting-lite.conf' <<'EOF'
[Seat:*]
user-session=lxqt
autologin-user=user
autologin-user-timeout=0
autologin-session=lxqt
EOF"
cat "$C/etc/lightdm/lightdm.conf.d/99-yuting-lite.conf"
# 删掉之前建的 yuting 用户（避免混淆，live-config 会建 user）
SU chroot "$C" userdel -r yuting 2>/dev/null || true

echo "=== [$(date +%T)] 5) isolinux 去掉 username 参数 ==="
SU sed -i 's/ username=yuting hostname=yuting//g' "$TREE/isolinux/live.cfg"
SU sed -i 's/username=yuting hostname=yuting//g' "$TREE/isolinux/menu.cfg" 2>/dev/null
cat "$TREE/isolinux/live.cfg" | head -6

echo "=== [$(date +%T)] 6) 验证 live-config 已装 ==="
for p in live-config live-config-systemd; do
  grep -q "^Package: $p$" "$C/var/lib/dpkg/status" 2>/dev/null && echo "OK $p installed" || echo "MISSING $p"
done

echo "=== [$(date +%T)] LIVECONFIG_DONE ==="
