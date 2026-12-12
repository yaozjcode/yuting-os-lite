#!/bin/bash
# 32位 Lite 补齐：LXQt核心已装，补中文/输入/DM/calamares/grub，移植配置
ROOT=/home/deepin1/chroot-lite-i386
SRC=/home/deepin1/chroot-clean
LOG=/home/deepin1/lite-i386-finish.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }
CH(){ SU chroot "$ROOT" "$@"; }

echo "=== [$(date +%T)] 0) 前置 ==="
SU chroot "$ROOT" dpkg --print-architecture
[ -e "$ROOT/usr/bin/startlxqt" ] && echo "OK LXQt核心已装" || { echo FAIL_NO_LXQT; exit 1; }

echo "=== [$(date +%T)] 1) 中文 locale + 字体 + 输入法 ==="
CH bash -c "DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends locales fonts-noto-cjk fonts-wqy-microhei ibus ibus-pinyin" 2>&1 | tail -12
echo "locale_rc=${PIPESTATUS[0]}"
SU sed -i 's/^# *zh_CN.UTF-8 UTF-8/zh_CN.UTF-8 UTF-8/' "$ROOT/etc/locale.gen"
CH locale-gen 2>&1 | tail -3
SU bash -c "printf 'LANG=zh_CN.UTF-8\n' > '$ROOT/etc/default/locale'"

echo "=== [$(date +%T)] 2) lightdm + 网络 + 默认会话 ==="
CH bash -c "DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends lightdm network-manager dbus-x11" 2>&1 | tail -12
echo "lightdm_rc=${PIPESTATUS[0]}"
SU mkdir -p "$ROOT/etc/lightdm/lightdm.conf.d"
SU bash -c "printf '[Seat:*]\nuser-session=lxqt\n' > '$ROOT/etc/lightdm/lightdm.conf.d/99-yuting-lite.conf'"

echo "=== [$(date +%T)] 3) Calamares + grub + squashfs-tools ==="
CH bash -c "DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends calamares grub-common grub2-common os-prober squashfs-tools" 2>&1 | tail -15
echo "calamares_rc=${PIPESTATUS[0]}"

echo "=== [$(date +%T)] 4) 品牌 + 版本 ==="
SU bash -c "cat > '$ROOT/etc/yuting-release' <<'EOF'
NAME=\"Yuting OS Lite\"
VERSION=\"1.0.3\"
ID=yuting
VERSION_ID=\"1.0.3\"
PRETTY_NAME=\"Yuting OS Lite 1.0.3 (i386)\"
EDITION=Lite
ARCH=i386
EOF"
SU bash -c "printf 'yuting-lite\n' > '$ROOT/etc/hostname'"

echo "=== [$(date +%T)] 5) 移植 Calamares 完整配置（普通版已验证） ==="
SU rm -rf "$ROOT/etc/calamares"
SU mkdir -p "$ROOT/etc/calamares"
SU cp -a "$SRC/etc/calamares/." "$ROOT/etc/calamares/"
echo "配置数: $(find "$ROOT/etc/calamares" -type f | wc -l)"
grep -n 'installEFIFallback' "$ROOT/etc/calamares/modules/bootloader.conf" 2>/dev/null
grep -n '^  - shellprocess$' "$ROOT/etc/calamares/settings.conf" 2>/dev/null
# efi-fix 脚本
SU mkdir -p "$ROOT/usr/local/bin"
SU cp -f "$SRC/usr/local/bin/yuting-efi-fix.sh" "$ROOT/usr/local/bin/yuting-efi-fix.sh"
SU chmod 755 "$ROOT/usr/local/bin/yuting-efi-fix.sh"
[ -s "$ROOT/usr/local/bin/yuting-efi-fix.sh" ] && echo "OK efi-fix"

echo "=== [$(date +%T)] 6) 反向验证 ==="
for f in usr/bin/startlxqt usr/bin/lxqt-session usr/bin/openbox usr/bin/qterminal \
         usr/bin/calamares usr/bin/python3 usr/sbin/grub-install \
         usr/local/bin/yuting-efi-fix.sh etc/yuting-release; do
  [ -e "$ROOT/$f" ] && echo "OK  $f" || echo "MISSING  $f"
done
echo "--- 内核 ---"
ls "$ROOT/boot/" 2>/dev/null | grep vmlinuz
echo "--- 会话 ---"
ls "$ROOT/usr/share/xsessions/" 2>/dev/null
echo "--- 版本 ---"
grep -E 'VERSION_ID|EDITION|PRETTY' "$ROOT/etc/yuting-release"
echo "--- 体积 ---"
du -sh "$ROOT" 2>/dev/null | tail -1

echo "=== [$(date +%T)] I386_FINISH_DONE ==="
