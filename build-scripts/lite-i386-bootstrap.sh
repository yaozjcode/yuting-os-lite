#!/bin/bash
# 32位 Lite：debootstrap 搭建 Debian 12 bookworm i386 基础系统
ROOT=/home/deepin1/chroot-lite-i386
LOG=/home/deepin1/lite-i386-bootstrap.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }

echo "=== [$(date +%T)] 0) 前置检查 ==="
avail=$(df -m /home/deepin1 | tail -1 | awk '{print $4}')
echo "可用空间 ${avail}MB"
DEBOOT=/usr/sbin/debootstrap
command -v "$DEBOOT" || DEBOOT=$(command -v debootstrap)
[ -n "$DEBOOT" ] || { echo FAIL_NO_DEBOOTSTRAP; exit 1; }
"$DEBOOT" --version | head -1
ls /usr/share/debootstrap/scripts/bookworm && echo "bookworm script OK"

echo "=== [$(date +%T)] 1) debootstrap i386 bookworm ==="
if [ -f "$ROOT/etc/debian_version" ]; then
  echo "基础系统已存在，跳过"
else
  SU mkdir -p "$ROOT"
  # 用清华源加速，include 基础中文locale所需
  SU "$DEBOOT" --arch=i386 --variant=minbase bookworm "$ROOT" \
    https://mirrors.tuna.tsinghua.edu.cn/debian 2>&1 | tail -30
  rc=${PIPESTATUS[0]}
  echo "debootstrap_rc=$rc"
  [ "$rc" -ne 0 ] && { echo FAIL_DEBOOTSTRAP; exit 1; }
fi

echo "=== [$(date +%T)] 2) 验证基础系统 ==="
cat "$ROOT/etc/debian_version"
SU chroot "$ROOT" dpkg --print-architecture
echo "--- 可执行 ---"
ls "$ROOT/bin/bash" "$ROOT/usr/bin/apt-get"

echo "=== [$(date +%T)] 3) 配置 apt 源 ==="
SU bash -c "cat > '$ROOT/etc/apt/sources.list' <<'EOF'
deb http://deb.debian.org/debian bookworm main
deb http://deb.debian.org/debian bookworm-updates main
deb http://mirrors.tuna.tsinghua.edu.cn/debian-security bookworm-security main
EOF"
cat "$ROOT/etc/apt/sources.list"
SU chroot "$ROOT" apt-get update -qq 2>&1 | tail -8

echo "=== [$(date +%T)] 4) 验证 i386 内核与 LXQt 候选包 ==="
echo "--- 内核 ---"
SU chroot "$ROOT" apt-cache policy linux-image-686-pae 2>&1 | head -8
echo "--- LXQt ---"
SU chroot "$ROOT" apt-cache policy lxqt-core 2>&1 | head -8
echo "--- calamares ---"
SU chroot "$ROOT" apt-cache policy calamares 2>&1 | head -8

echo "--- 体积 ---"
du -sh "$ROOT"

echo "=== [$(date +%T)] I386_BOOTSTRAP_DONE ==="
