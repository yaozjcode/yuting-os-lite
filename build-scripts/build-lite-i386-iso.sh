#!/bin/bash
# 32位 Lite ISO 打包：新建 isotree（32位内核/initrd + i386 squashfs + BIOS/UEFI32 引导）
R=/home/deepin1/repack
C=/home/deepin1/chroot-lite-i386
TREE=/home/deepin1/repack/lite-isotree-i386
SQ=/home/deepin1/repack/filesystem.squashfs.lite-i386
OUT=/home/deepin1/repack/yuting-1.0.3-lite-i386.iso
LOG=/home/deepin1/build-lite-i386-iso.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }

echo "=== [$(date +%T)] 0) 前置检查 ==="
[ -f "$C/boot/vmlinuz-6.1.0-58-686-pae" ] || { echo FAIL_NO_KERNEL; exit 1; }
[ -e "$C/usr/bin/startlxqt" ] && echo "OK LXQt" || { echo FAIL_NO_LXQT; exit 1; }
[ -e "$C/usr/bin/calamares" ] && echo "OK Calamares" || { echo FAIL_NO_CALAMARES; exit 1; }
avail=$(df -m /home/deepin1 | tail -1 | awk '{print $4}')
echo "可用 ${avail}MB"
[ "$avail" -gt 3500 ] || { echo FAIL_LOW_DISK; exit 1; }

echo "=== [$(date +%T)] 1) mksquashfs (xz) ==="
rm -f "$SQ"
SU mksquashfs "$C" "$SQ" -comp xz -no-progress -noappend 2>&1 | tail -5
[ -s "$SQ" ] || { echo FAIL_SQ; exit 2; }
echo "squashfs: $(du -h "$SQ"|cut -f1)"
N=$(unsquashfs -ll "$SQ" 2>/dev/null | grep -c 'deepin1/deepin1')
echo "deepin1属主=$N (必须0)"
[ "$N" -eq 0 ] || { echo FAIL_SQ_OWNER; exit 3; }

echo "=== [$(date +%T)] 2) 建 isotree ==="
rm -rf "$TREE"
SU cp -a "$R/isotree" "$TREE" || { echo FAIL_TREE; exit 1; }
# 换 i386 squashfs
SU cp -f "$SQ" "$TREE/live/filesystem.squashfs"
# 拷 32 位内核/initrd 到 live，并保留原来的（改名区分）
VMLINUZ=$(basename $(ls "$C"/boot/vmlinuz-*-686-pae | head -1))
INITRD=$(basename $(ls "$C"/boot/initrd.img-*-686-pae | head -1))
echo "内核=$VMLINUZ initrd=$INITRD"
SU cp -f "$C/boot/$VMLINUZ" "$TREE/live/$VMLINUZ"
SU cp -f "$C/boot/$INITRD" "$TREE/live/$INITRD"
# 改 live.cfg 指向 32 位内核（BIOS 主场景）
SU bash -c "cat > '$TREE/isolinux/live.cfg' <<'EOF'
label live-i386
	menu label ^体验屿汀 OS Lite（32位）
	menu default
	linux /live/$VMLINUZ
	initrd /live/$INITRD
	append boot=live components username=yuting hostname=yuting locales=zh_CN.UTF-8 lang=zh_CN.UTF-8 keyboard-layouts=us

label live-i386-failsafe
	menu label 屿汀 OS Lite（安全模式）
	linux /live/$VMLINUZ
	initrd /live/$INITRD
	append boot=live components memtest noapic noapm nodma nomce nolapic nomodeset nosmp nosplash vga=788
EOF"
echo "--- live.cfg ---"
cat "$TREE/isolinux/live.cfg"
# filesystem.size
SU bash -c "stat -c%s '$SQ' > '$TREE/live/filesystem.size'"
# 更新校验
cd "$TREE"
find . -type f ! -name md5sum.txt ! -name sha256sum.txt -print0 | xargs -0 md5sum > md5sum.txt
find . -type f ! -name md5sum.txt ! -name sha256sum.txt -print0 | xargs -0 sha256sum > sha256sum.txt

echo "=== [$(date +%T)] 3) xorriso 重建 ISO（BIOS + UEFI32） ==="
rm -f "$OUT"
xorriso -as mkisofs -o "$OUT" \
  -V 'YUTING_LITE_I386' \
  --modification-date='2026120505580300' \
  -partition_cyl_align off \
  -partition_offset 16 \
  --mbr-force-bootable \
  -iso_mbr_part_type 0x00 \
  -c '/isolinux/boot.cat' \
  -b '/isolinux/isolinux.bin' \
  -no-emul-boot -boot-load-size 4 -boot-info-table \
  -eltorito-alt-boot \
  -e '/boot/grub/efi.img' \
  -no-emul-boot -boot-load-size 10368 \
  -isohybrid-gpt-basdat \
  -isohybrid-mbr --interval:local_fs:0s-15s:zero_mbrpt,zero_gpt:"$R/yuting-final.iso" \
  "$TREE" 2>&1 | tail -5
[ -s "$OUT" ] || { echo NO_ISO; exit 4; }
ISOSZ=$(stat -c%s "$OUT"); echo "ISO字节=$ISOSZ ($(du -h "$OUT"|cut -f1))"

echo "=== [$(date +%T)] 4) 成品 ISO 反向验证 ==="
xorriso -osirrox on -indev "$OUT" -extract /live/filesystem.squashfs "$R/verify-lite-i386-sq" 2>&1 | tail -1
echo "--- 版本 ---"
unsquashfs -cat "$R/verify-lite-i386-sq" etc/yuting-release 2>/dev/null | grep -E 'VERSION_ID|EDITION|ARCH'
echo "--- LXQt ---"
unsquashfs -ll "$R/verify-lite-i386-sq" usr/bin/startlxqt 2>/dev/null | grep startlxqt && echo OK_LXQT
echo "--- Calamares ---"
unsquashfs -ll "$R/verify-lite-i386-sq" usr/bin/calamares 2>/dev/null | grep calamares && echo OK_CALAMARES
echo "--- 内核在ISO里 ---"
xorriso -indev "$OUT" -find /live -maxdepth 1 -type f -exec echo {} 2>/dev/null | grep -E '686|vmlinuz|initrd' | head
echo "--- bootia32 ---"
xorriso -indev "$OUT" -find /EFI/boot -exec echo {} 2>/dev/null | grep -i ia32 && echo OK_BOOTIA32
echo "--- 引导记录 ---"
xorriso -indev "$OUT" -report_el_torito as_mkisofs 2>&1 | grep -E '^-b |^-e ' | head -3
echo "--- SHA256 ---"
sha256sum "$OUT" | tee "$R/LITE-I386-SHA256.txt"

echo "=== [$(date +%T)] BUILD_LITE_I386_DONE ==="
