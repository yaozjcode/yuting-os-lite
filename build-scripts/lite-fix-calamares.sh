#!/bin/bash
# 补齐 64位 Lite 被误删的 Calamares + 移植 UEFI 引导修复
C=/home/deepin1/chroot-lite-amd64
SRC=/home/deepin1/chroot-clean
LOG=/home/deepin1/lite-fix-calamares.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }
CH(){ SU chroot "$C" "$@"; }

echo "=== [$(date +%T)] 1) apt 重装 calamares + 依赖 ==="
CH bash -c "DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends calamares squashfs-tools" 2>&1 | tail -20
echo "install_rc=${PIPESTATUS[0]}"
[ -e "$C/usr/bin/calamares" ] && echo "OK calamares就位" || { echo FAIL_NO_CALAMARES; exit 1; }

echo "=== [$(date +%T)] 2) 移植 UEFI 引导修复（efi-fix 脚本 + shellprocess 序列） ==="
# 从原系统拷贝已验证的 efi-fix 脚本
SU mkdir -p "$C/usr/local/bin"
SU cp -f "$SRC/usr/local/bin/yuting-efi-fix.sh" "$C/usr/local/bin/yuting-efi-fix.sh"
SU chmod 755 "$C/usr/local/bin/yuting-efi-fix.sh"
[ -s "$C/usr/local/bin/yuting-efi-fix.sh" ] && echo "OK efi-fix脚本" || echo "WARN efi-fix拷贝失败"

# shellprocess 配置
SU cp -f "$SRC/etc/calamares/modules/shellprocess.conf" "$C/etc/calamares/modules/shellprocess.conf" 2>/dev/null && echo "OK shellprocess.conf" || echo "WARN shellprocess.conf"
# bootloader.conf 开启 fallback
if [ -f "$C/etc/calamares/modules/bootloader.conf" ]; then
  SU sed -i 's/^installEFIFallback:.*/installEFIFallback: true/' "$C/etc/calamares/modules/bootloader.conf"
  grep -q 'installEFIFallback: true' "$C/etc/calamares/modules/bootloader.conf" && echo "OK fallback" || echo "WARN fallback键不存在"
fi
# settings.conf 序列：在 bootloader 后插入 shellprocess（若缺）
SEQ="$C/etc/calamares/settings.conf"
if [ -f "$SEQ" ]; then
  if ! grep -q '^  - shellprocess$' "$SEQ"; then
    SU sed -i '/^  - bootloader$/a\  - shellprocess' "$SEQ"
    echo "OK 插入shellprocess序列"
  else
    echo "序列已含shellprocess"
  fi
  grep -n -A3 'bootloader' "$SEQ" | head -8
fi

echo "=== [$(date +%T)] 3) 设置 LXQt 相关品牌（桌面会话确认） ==="
ls "$C/usr/share/xsessions/" 2>/dev/null
grep -q 'user-session=lxqt' "$C/etc/lightdm/lightdm.conf.d/99-yuting-lite.conf" 2>/dev/null && echo "OK lxqt默认会话"

echo "=== [$(date +%T)] 4) 反向验证 ==="
for f in usr/bin/calamares usr/bin/startlxqt usr/local/bin/yuting-efi-fix.sh \
         etc/calamares/modules/shellprocess.conf etc/yuting-release; do
  [ -e "$C/$f" ] && echo "OK  $f" || echo "MISSING  $f"
done
echo "--- 版本 ---"
grep -E 'VERSION_ID|EDITION' "$C/etc/yuting-release"
echo "--- 体积 ---"
du -sh "$C" 2>/dev/null | tail -1

echo "=== [$(date +%T)] LITE_FIX_CALAMARES_DONE ==="
