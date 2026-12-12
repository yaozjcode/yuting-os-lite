#!/bin/bash
# 64位 Lite ISO 打包：复用现有 isotree，替换精简后的 squashfs
R=/home/deepin1/repack
C=/home/deepin1/chroot-lite-amd64
TREE=/home/deepin1/repack/lite-isotree-amd64
SQ=/home/deepin1/repack/filesystem.squashfs.lite-amd64
OUT=/home/deepin1/repack/yuting-1.0.3-lite-amd64.iso
LOG=/home/deepin1/build-lite-amd64-iso.log
exec > "$LOG" 2>&1
SU(){ echo deepin | command sudo -S "$@" 2>/dev/null; }

echo "=== [$(date +%T)] 0) 前置检查 ==="
[ -f "$C/etc/yuting-release" ] || { echo FAIL_NO_CHROOT; exit 1; }
grep -q 'EDITION=Lite' "$C/etc/yuting-release" && echo "OK Lite标记" || { echo FAIL_NO_LITE_MARK; exit 1; }
[ -e "$C/usr/bin/startlxqt" ] && echo "OK LXQt" || { echo FAIL_NO_LXQT; exit 1; }

echo "=== [$(date +%T)] 1) mksquashfs (xz) ==="
rm -f "$SQ"
SU mksquashfs "$C" "$SQ" -comp xz -no-progress -noappend 2>&1 | tail -5
[ -s "$SQ" ] || { echo FAIL_SQ; exit 2; }
echo "squashfs 大小: $(du -h "$SQ" | cut -f1)"
# 属主检查
N=$(unsquashfs -ll "$SQ" 2>/dev/null | grep -c 'deepin1/deepin1')
echo "sq里deepin1属主文件数=$N (必须0)"
[ "$N" -eq 0 ] || { echo FAIL_SQ_OWNER; exit 3; }

echo "=== [$(date +%T)] 2) 准备 isotree 副本 ==="
rm -rf "$TREE"
SU cp -a "$R/isotree" "$TREE" || { echo FAIL_TREE_COPY; exit 1; }
SU cp -f "$SQ" "$TREE/live/filesystem.squashfs"
# filesystem.size
SZ=$(stat -c%s "$SQ")
echo "$SZ" > "$TREE/live/filesystem.size"
# 更新校验清单
cd "$TREE"
find . -type f ! -name md5sum.txt ! -name sha256sum.txt -print0 | xargs -0 md5sum > md5sum.txt
find . -type f ! -name md5sum.txt ! -name sha256sum.txt -print0 | xargs -0 sha256sum > sha256sum.txt
echo "校验清单完成"

echo "=== [$(date +%T)] 3) xorriso 重建 ISO ==="
rm -f "$OUT"
xorriso -as mkisofs -o "$OUT" \
  -V 'YUTING_LITE_AMD64' \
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
xorriso -osirrox on -indev "$OUT" -extract /live/filesystem.squashfs "$R/verify-lite-amd64-sq" 2>&1 | tail -1
echo "--- 版本标识 ---"
unsquashfs -cat "$R/verify-lite-amd64-sq" etc/yuting-release 2>/dev/null | grep -E 'VERSION_ID|PRETTY_NAME|EDITION'
echo "--- LXQt 会话 ---"
unsquashfs -ll "$R/verify-lite-amd64-sq" usr/bin/startlxqt 2>/dev/null | grep startlxqt && echo OK_LXQT_IN_ISO
echo "--- 重型包应已移除 ---"
for p in firefox thunderbird soffice gimp; do
  unsquashfs -ll "$R/verify-lite-amd64-sq" usr/bin/$p 2>/dev/null | grep -q "$p$" && echo "WARN 仍有 $p" || echo "OK 无 $p"
done
echo "--- 引导记录 ---"
xorriso -indev "$OUT" -report_el_torito as_mkisofs 2>&1 | grep -E '^-b |^-e |isolinux|efi.img' | head -5
echo "--- SHA256 ---"
sha256sum "$OUT" | tee "$R/LITE-AMD64-SHA256.txt"

echo "=== [$(date +%T)] BUILD_LITE_AMD64_DONE ==="
