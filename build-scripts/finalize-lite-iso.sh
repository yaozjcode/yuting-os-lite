#!/bin/bash
# 统一修正 Lite ISO：启动图版本号 + 菜单英文（解决32位乱码）+ 重新生成ISO
R=/home/deepin1/repack
LOG=/home/deepin1/finalize-lite.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }

fix_tree(){
  local TREE="$1" arch="$2"
  echo "=== [$(date +%T)] 修正 isotree: $arch ==="

  # 1) 替换启动图
  SU cp -f /home/deepin1/splash-103.png "$TREE/isolinux/splash.png"
  SU cp -f /home/deepin1/grub-splash-103.png "$TREE/boot/grub/splash.png"
  echo "OK 启动图已换 1.0.3"

  # 2) menu.cfg 版本号 + 全英文菜单（32位 BIOS 中文字体缺失会乱码）
  SU bash -c "cat > '$TREE/isolinux/menu.cfg' <<'EOF'
menu hshift 0
menu width 82

menu title Yuting OS Lite 1.0.3 - Boot Menu
include stdmenu.cfg
include live.cfg

label install-yuting
	menu label ^Install Yuting OS Lite (Graphical)
	linux /live/$( [ "$arch" = i386 ] && echo vmlinuz-6.1.0-58-686-pae || echo vmlinuz )
	initrd /live/$( [ "$arch" = i386 ] && echo initrd.img-6.1.0-58-686-pae || echo initrd.img-6.1.0-57-amd64 )
	append boot=live components locales=zh_CN.UTF-8 lang=zh_CN.UTF-8 keyboard-layouts=us yuting-install

menu clear
EOF"

  # 3) live.cfg 英文
  if [ "$arch" = i386 ]; then
    SU bash -c "cat > '$TREE/isolinux/live.cfg' <<'EOF'
label live-i386
	menu label ^Try Yuting OS Lite (32-bit)
	menu default
	linux /live/vmlinuz-6.1.0-58-686-pae
	initrd /live/initrd.img-6.1.0-58-686-pae
	append boot=live components locales=zh_CN.UTF-8 lang=zh_CN.UTF-8 keyboard-layouts=us

label live-i386-failsafe
	menu label Yuting OS Lite (Safe Mode)
	linux /live/vmlinuz-6.1.0-58-686-pae
	initrd /live/initrd.img-6.1.0-58-686-pae
	append boot=live components memtest noapic noapm nodma nomce nolapic nomodeset nosmp nosplash vga=788
EOF"
  else
    SU bash -c "cat > '$TREE/isolinux/live.cfg' <<'EOF'
label live-amd64
	menu label ^Try Yuting OS Lite (64-bit)
	menu default
	linux /live/vmlinuz
	initrd /live/initrd.img-6.1.0-57-amd64
	append boot=live components locales=zh_CN.UTF-8 lang=zh_CN.UTF-8 keyboard-layouts=us

label live-amd64-failsafe
	menu label Yuting OS Lite (Safe Mode)
	linux /live/vmlinuz
	initrd /live/initrd.img-6.1.0-57-amd64
	append boot=live components memtest noapic noapm nodma nomce nolapic nomodeset nosmp nosplash vga=788
EOF"
  fi

  # 4) stdmenu.cfg 提示语英文
  SU sed -i 's/按回车启动，或按 TAB 编辑菜单项/Press ENTER to boot, or TAB to edit/' "$TREE/isolinux/stdmenu.cfg" 2>/dev/null

  # 5) 根目录 README 换成 Lite 专属版
  #    原文件从标准版镜像继承：标题写 1.0.2，正文还写着 Cinnamon / open-desktop，
  #    与 Lite 的 LXQt + lite ISO 完全不符。这里整份替换，而非只改版本号。
  SU cp -f /home/deepin1/lite-readme-103.md "$TREE/README.md"
  echo "OK 根目录 README 已换 Lite 专属 1.0.3"

  echo "--- menu.cfg ---"
  head -8 "$TREE/isolinux/menu.cfg"
  echo "--- live.cfg ---"
  head -5 "$TREE/isolinux/live.cfg"
  echo "--- 残留1.0.2检查(应只剩非显示文件) ---"
  grep -rl '1\.0\.2' "$TREE/isolinux/" 2>/dev/null || echo "OK isolinux无1.0.2"

  # 6) 重算校验
  cd "$TREE"
  find . -type f ! -name md5sum.txt ! -name sha256sum.txt -print0 | xargs -0 md5sum > md5sum.txt
  find . -type f ! -name md5sum.txt ! -name sha256sum.txt -print0 | xargs -0 sha256sum > sha256sum.txt
  echo "OK 校验清单更新"
}

rebuild_iso(){
  local TREE="$1" arch="$2"
  local OUT="$R/yuting-1.0.3-lite-$arch.iso"
  local VOL="YUTING_LITE_$( [ "$arch" = i386 ] && echo I386 || echo AMD64 )"
  echo "=== [$(date +%T)] 重生成 ISO: $arch ==="
  rm -f "$OUT"
  xorriso -as mkisofs -o "$OUT" \
    -V "$VOL" \
    --modification-date='2026120505580300' \
    -partition_cyl_align off -partition_offset 16 \
    --mbr-force-bootable -iso_mbr_part_type 0x00 \
    -c '/isolinux/boot.cat' -b '/isolinux/isolinux.bin' \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -eltorito-alt-boot -e '/boot/grub/efi.img' \
    -no-emul-boot -boot-load-size 10368 \
    -isohybrid-gpt-basdat \
    -isohybrid-mbr --interval:local_fs:0s-15s:zero_mbrpt,zero_gpt:"$R/yuting-final.iso" \
    "$TREE" 2>&1 | tail -3
  [ -s "$OUT" ] || { echo "FAIL_NO_ISO_$arch"; return 1; }
  echo "ISO: $(du -h "$OUT"|cut -f1)"
  echo "=== SHA256 $arch ==="
  sha256sum "$OUT" | tee "$R/LITE-$arch-FINAL-SHA256.txt"
}

fix_tree "$R/lite-isotree-amd64" amd64
fix_tree "$R/lite-isotree-i386" i386
rebuild_iso "$R/lite-isotree-amd64" amd64
rebuild_iso "$R/lite-isotree-i386" i386

echo "=== [$(date +%T)] FINALIZE_LITE_DONE ==="
