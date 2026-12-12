#!/bin/bash
# 修复 32位 initrd 缺 live-boot 导致 live 启动 panic
C=/home/deepin1/chroot-lite-i386
LOG=/home/deepin1/fix-i386-liveboot.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }
CH(){ SU chroot "$C" "$@"; }

echo "=== [$(date +%T)] 1) 安装 live-boot + initramfs 工具 ==="
CH bash -c "DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends live-boot live-boot-initramfs-tools" 2>&1 | tail -20
echo "install_rc=${PIPESTATUS[0]}"

echo "=== [$(date +%T)] 2) 重新生成 initrd ==="
CH bash -c "update-initramfs -u -k 6.1.0-58-686-pae" 2>&1 | tail -10
echo "initramfs_rc=${PIPESTATUS[0]}"

echo "=== [$(date +%T)] 3) 验证新 initrd 含 live-boot 脚本 ==="
IRD="$C/boot/initrd.img-6.1.0-58-686-pae"
echo "--- initrd 格式 ---"
file "$IRD"
echo "--- 解压到临时目录 ---"
SU rm -rf /tmp/ird-check
SU mkdir -p /tmp/ird-check
# 统一用 su 到 root 在目标目录里解压，避免 cwd 问题
if file "$IRD" | grep -qi zstd; then
  SU bash -c "cd /tmp/ird-check && zstd -dc '$IRD' | cpio -idm --quiet 2>/dev/null"
elif file "$IRD" | grep -qi gzip; then
  SU bash -c "cd /tmp/ird-check && zcat '$IRD' | cpio -idm --quiet 2>/dev/null"
else
  SU bash -c "cd /tmp/ird-check && cat '$IRD' | cpio -idm --quiet 2>/dev/null"
fi
echo "--- live 相关脚本 ---"
SU find /tmp/ird-check -iname '*live*' 2>/dev/null | head -15
LIVE=$(SU find /tmp/ird-check -iname '*live*' 2>/dev/null | wc -l)
if [ "$LIVE" -gt 0 ]; then
  echo "OK 新initrd含 $LIVE 个 live 脚本"
else
  echo "FAIL 仍无live脚本"
fi

echo "=== [$(date +%T)] 4) initrd 大小 ==="
ls -lh "$IRD"

echo "=== [$(date +%T)] FIX_LIVEBOOT_DONE ==="
