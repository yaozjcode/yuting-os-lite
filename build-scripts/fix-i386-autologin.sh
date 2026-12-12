#!/bin/bash
# 32位 Lite：配置 lightdm 自动登录 live 用户（yuting），让老机器开机直达桌面
C=/home/deepin1/chroot-lite-i386
LOG=/home/deepin1/fix-i386-autologin.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }

echo "=== [$(date +%T)] 1) 配置 lightdm 自动登录 ==="
SU bash -c "cat > '$C/etc/lightdm/lightdm.conf.d/99-yuting-lite.conf' <<'EOF'
[Seat:*]
user-session=lxqt
autologin-user=yuting
autologin-user-timeout=0
autologin-session=lxqt
EOF"
cat "$C/etc/lightdm/lightdm.conf.d/99-yuting-lite.conf"

echo "=== [$(date +%T)] 2) 创建 yuting 用户（live-boot 运行时会重建，但确保 lightdm 有目标） ==="
if grep -q '^yuting:' "$C/etc/passwd"; then
  echo "yuting 用户已存在"
else
  SU chroot "$C" useradd -m -s /bin/bash yuting 2>/dev/null
  SU chroot "$C" bash -c "echo 'yuting:yuting' | chpasswd" 2>/dev/null
  echo "已创建 yuting 用户"
fi
grep '^yuting:' "$C/etc/passwd"

echo "=== [$(date +%T)] 3) 确保 lightdm 在 multi-user.target 启用 ==="
SU chroot "$C" systemctl enable lightdm 2>&1 | tail -3
ls -l "$C/etc/systemd/system/multi-user.target.wants/lightdm.service" 2>/dev/null || echo "检查 display-manager.service"
ls -l "$C/etc/systemd/system/display-manager.service" 2>/dev/null

echo "=== [$(date +%T)] 4) 验证 ==="
grep -rn 'autologin-user' "$C/etc/lightdm/" 2>/dev/null | grep -v '^.*#'
echo "=== [$(date +%T)] AUTOGIN_DONE ==="
