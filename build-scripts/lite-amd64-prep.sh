#!/bin/bash
# 64位 Lite：从现有 chroot 派生精简系统 + LXQt 桌面
SRC=/home/deepin1/chroot-clean
DST=/home/deepin1/chroot-lite-amd64
LOG=/home/deepin1/lite-amd64-prep.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }
CH(){ SU chroot "$DST" "$@"; }

echo "=== [$(date +%T)] 0) 前置检查 ==="
[ -d "$SRC" ] || { echo FAIL_NO_SRC; exit 1; }
avail=$(df -m /home/deepin1 | tail -1 | awk '{print $4}')
echo "可用空间 ${avail}MB"
[ "$avail" -gt 11000 ] || { echo FAIL_LOW_DISK_${avail}; exit 1; }

if [ -d "$DST" ]; then
  echo "DST 已存在，跳过复制"
else
  echo "=== [$(date +%T)] 1) 复制 chroot (约5.9G) ==="
  SU cp -a "$SRC" "$DST" || { echo FAIL_COPY; exit 1; }
  echo "复制完成"
fi
du -sh "$DST"

echo "=== [$(date +%T)] 2) 清理教育版残留标记与授权组件 ==="
# yuting-release: 去掉教育版标记，加 Lite 标记
SU sed -i '/^EDITION=/d; /^TRIAL_DAYS=/d' "$DST/etc/yuting-release"
echo 'EDITION=Lite' >> /tmp/yr-lite 2>/dev/null
SU bash -c "echo 'EDITION=Lite' >> '$DST/etc/yuting-release'"
echo "--- yuting-release ---"
cat "$DST/etc/yuting-release"
# 删除教育版授权组件
for f in usr/local/bin/yuting-edu usr/local/bin/license_core.py usr/local/bin/yuting-edu-enforce \
         etc/systemd/system/yuting-edu-check.service etc/systemd/system/yuting-edu-check.timer \
         etc/systemd/system/multi-user.target.wants/yuting-edu-check.timer; do
  [ -e "$DST/$f" ] && SU rm -f "$DST/$f" && echo "removed $f"
done
[ -d "$DST/usr/share/doc/yuting-edu" ] && SU rm -rf "$DST/usr/share/doc/yuting-edu" && echo "removed doc/yuting-edu"
# skel/Desktop 里中文激活入口（按内容匹配，规避中文名编码问题）
find "$DST/etc/skel/Desktop" -type f -name '*.desktop' 2>/dev/null | while read f; do
  grep -q 'yuting-edu' "$f" && SU rm -f "$f" && echo "removed $(basename "$f")"
done

echo "=== [$(date +%T)] 3) apt 更新并标记关键包为手动安装（防 autoremove 误删） ==="
CH apt-get update -qq 2>&1 | tail -5
for p in calamares linux-image-6.1.0-57-amd64 grub-common grub2-common \
         python3 lightdm locales sudo; do
  CH apt-mark manual "$p" 2>/dev/null && echo "manual: $p"
done

echo "=== [$(date +%T)] 4) 卸载重型包 ==="
PURGE="firefox-esr thunderbird \
 libreoffice-core libreoffice-common libreoffice-writer libreoffice-calc libreoffice-impress libreoffice-draw libreoffice-math libreoffice-base libreoffice-l10n-zh-cn libreoffice-help-zh-cn \
 gimp gimp-data vlc vlc-l10n vlc-plugin-base rhythmbox totem gnome-user-docs \
 bibata-cursor-theme fonts-noto-extra fonts-noto-cjk-extra fonts-noto-ui-extra \
 libwebkit2gtk-4.0-37 libwebkit2gtk-4.1-0 libqt5webkit5 \
 gcc-12 g++-12 cpp-12 git guile-3.0-libs mate-themes pocketsphinx-en-us libjs-mathjax"
CH bash -c "DEBIAN_FRONTEND=noninteractive apt-get purge -y $PURGE" 2>&1 | tail -20
echo "purge_rc=${PIPESTATUS[0]}"

echo "=== [$(date +%T)] 5) autoremove 清理孤立依赖 ==="
CH bash -c "DEBIAN_FRONTEND=noninteractive apt-get autoremove --purge -y" 2>&1 | tail -20
CH apt-get clean
echo "--- 清理后体积 ---"
du -sh "$DST"

echo "=== [$(date +%T)] 6) 安装 LXQt 轻量桌面（不装推荐包） ==="
CH bash -c "DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends lxqt-core lxqt-session lxqt-config lxqt-panel openbox qterminal pcmanfm-qt" 2>&1 | tail -25
echo "install_rc=${PIPESTATUS[0]}"

echo "=== [$(date +%T)] 7) 设置 LXQt 为默认会话 ==="
echo "--- 当前 lightdm 配置 ---"
grep -rn 'user-session' "$DST/etc/lightdm/" 2>/dev/null | head
SU mkdir -p "$DST/etc/lightdm/lightdm.conf.d"
SU bash -c "printf '[Seat:*]\nuser-session=lxqt\n' > '$DST/etc/lightdm/lightdm.conf.d/99-yuting-lite.conf'"
cat "$DST/etc/lightdm/lightdm.conf.d/99-yuting-lite.conf"

echo "=== [$(date +%T)] 8) 反向验证 ==="
echo "--- LXQt 会话文件 ---"
ls -la "$DST/usr/share/xsessions/" 2>/dev/null
echo "--- 关键组件 ---"
for f in usr/bin/startlxqt usr/bin/lxqt-session usr/bin/openbox usr/bin/qterminal \
         usr/bin/calamares usr/bin/python3 usr/sbin/grub-install; do
  [ -e "$DST/$f" ] && echo "OK  $f" || echo "MISSING  $f"
done
echo "--- 教育版残留（应为空）---"
grep -rl 'yuting-edu\|TRIAL_DAYS\|Education' "$DST/etc/yuting-release" "$DST/etc/systemd/system" 2>/dev/null | head
echo "--- 重型包残留（应为空）---"
for p in firefox-esr thunderbird libreoffice-core gimp vlc; do
  grep -q "^Package: $p$" "$DST/var/lib/dpkg/status" 2>/dev/null && echo "STILL: $p"
done
echo "--- 最终体积 ---"
du -sh "$DST"
df -h /home/deepin1 | tail -1

echo "=== [$(date +%T)] LITE_AMD64_PREP_DONE ==="
