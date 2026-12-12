#!/bin/bash
# 把普通版已验证的整套 Calamares 配置移植到 Lite（amd64 + i386 通用）
SRC=/home/deepin1/chroot-clean
LOG=/home/deepin1/lite-copy-calamares-cfg.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }

copy_cfg(){
  local DST="$1" arch="$2"
  echo "=== [$(date +%T)] 移植 Calamares 配置 -> $DST ($arch) ==="
  [ -d "$DST/etc/calamares" ] && SU rm -rf "$DST/etc/calamares"
  SU mkdir -p "$DST/etc/calamares"
  SU cp -a "$SRC/etc/calamares/." "$DST/etc/calamares/"
  echo "文件数: $(find "$DST/etc/calamares" -type f | wc -l)"

  # 品牌文案改为 Lite（若 branding.desc 里有产品描述）
  BD="$DST/etc/calamares/branding/yuting/branding.desc"
  if [ -f "$BD" ]; then
    SU sed -i 's/Yuting OS 1\.0\.3/Yuting OS Lite 1.0.3/g' "$BD" 2>/dev/null
    echo "--- branding 关键行 ---"
    grep -iE 'productName|version|shortProductName' "$BD" | head -5
  fi

  # 确认 UEFI 修复三要素（fallback / shellprocess conf / 序列）
  echo "--- fallback ---"
  grep -n 'installEFIFallback' "$DST/etc/calamares/modules/bootloader.conf" 2>/dev/null
  echo "--- shellprocess conf ---"
  grep -n 'yuting-efi-fix' "$DST/etc/calamares/modules/shellprocess.conf" 2>/dev/null
  echo "--- 序列 shellprocess ---"
  grep -n '^  - shellprocess$' "$DST/etc/calamares/settings.conf" 2>/dev/null

  # efi-fix 脚本必须在目标系统里（shellprocess 会调用）
  if [ -f "$SRC/usr/local/bin/yuting-efi-fix.sh" ]; then
    SU mkdir -p "$DST/usr/local/bin"
    SU cp -f "$SRC/usr/local/bin/yuting-efi-fix.sh" "$DST/usr/local/bin/yuting-efi-fix.sh"
    SU chmod 755 "$DST/usr/local/bin/yuting-efi-fix.sh"
    echo "OK efi-fix脚本就位"
  else
    echo "WARN 源系统无 efi-fix脚本"
  fi
}

copy_cfg /home/deepin1/chroot-lite-amd64 amd64
# i386 只在桌面装完后才有 /etc/calamares，若目录存在则拷
[ -d /home/deepin1/chroot-lite-i386/etc ] && copy_cfg /home/deepin1/chroot-lite-i386 i386 || echo "i386 尚未就绪，稍后单独处理"

echo "=== [$(date +%T)] COPY_CFG_DONE ==="
