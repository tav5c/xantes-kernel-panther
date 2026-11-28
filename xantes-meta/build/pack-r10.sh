#!/bin/bash
set -euo pipefail

PROJ="/home/tav/Projects/androidGibberish/xantes-kernel-6.12"
OUT_K="/home/tav/.kbuild/yaap12-out"
WORK="/home/tav/.kbuild/yaap12-r10-pack"
STRIP="/home/tav/tools/yaap-toolchain/bin/llvm-strip"

rm -rf "$WORK/ko" "$WORK/vkb_work" "$WORK/mnt" "$WORK/out"
mkdir -p "$WORK/ko" "$WORK/vkb_work" "$WORK/mnt" "$WORK/out"

echo "=== 1. Stage & strip all built .ko modules ==="
while IFS= read -r -d '' f; do
  base="$(basename "$f")"
  cp "$f" "$WORK/ko/$base"
  "$STRIP" --strip-debug "$WORK/ko/$base"
done < <(/usr/bin/find "$OUT_K" -name '*.ko' -print0)
echo "Staged $(/usr/bin/find "$WORK/ko" -name '*.ko' | wc -l) stripped .ko modules"

echo "=== 2. Pack boot.img (splice-keep-tail.py) ==="
python3 "$PROJ/build/splice-keep-tail.py" \
  "$PROJ/pack-base/boot.img" \
  "$OUT_K/arch/arm64/boot/Image.legacy.lz4" \
  "$WORK/out/boot.img"

echo "=== 3. Pack vendor_kernel_boot.img ==="
cp "$PROJ/pack-base/vendor_kernel_boot.img" "$WORK/vkb_work/vendor_kernel_boot.img"
(
  cd "$WORK/vkb_work"
  magiskboot unpack vendor_kernel_boot.img || true
  if [ -f ramdisk.cpio ]; then
    CPIO_FILE="ramdisk.cpio"
  else
    CPIO_FILE="$(ls vendor_ramdisk/* | head -n 1)"
  fi
  echo "Ramdisk file: $CPIO_FILE"
  mkdir -p ramdisk_root
  ( cd ramdisk_root && cpio -idmu < "../$CPIO_FILE" 2>/dev/null )

  replaced=0; kept=0
  while IFS= read -r -d '' dst; do
    b="$(basename "$dst")"
    if [ -f "$WORK/ko/$b" ]; then
      cp "$WORK/ko/$b" "$dst"
      replaced=$((replaced + 1))
    else
      echo "  [vkb] kept stock (not in r8): $b"
      kept=$((kept + 1))
    fi
  done < <(/usr/bin/find ramdisk_root -name '*.ko' -print0)
  echo "vendor_kernel_boot: replaced=$replaced kept=$kept"

  ( cd ramdisk_root && /usr/bin/find . | cpio -H newc -o 2>/dev/null ) > "$CPIO_FILE"
  rm -rf ramdisk_root
  magiskboot repack vendor_kernel_boot.img "$WORK/out/vendor_kernel_boot.img"
)

pack_dlkm() {
  local name="$1"
  local img="$WORK/out/${name}.img"
  echo "=== 4. Pack ${name}.img (in-place ext4, preserves SELinux xattrs) ==="
  cp "$PROJ/pack-base/${name}.img" "$img"
  avbtool erase_footer --image "$img" 2>/dev/null || true
  truncate -s +32M "$img"
  e2fsck -f -y "$img" >/dev/null 2>&1 || true
  resize2fs "$img" >/dev/null 2>&1
  e2fsck -f -y -E unshare_blocks "$img" >/dev/null 2>&1 || true

  sudo mount -o rw,loop "$img" "$WORK/mnt"
  echo "  [$name] layout: $(ls "$WORK/mnt/lib/modules" 2>/dev/null | head -n 5 | tr '\n' ' ')"
  local replaced=0 kept=0
  while IFS= read -r -d '' dst; do
    b="$(basename "$dst")"
    if [ -f "$WORK/ko/$b" ]; then
      sudo sh -c 'cat "$1" > "$2"' _ "$WORK/ko/$b" "$dst"
      replaced=$((replaced + 1))
    else
      echo "  [$name] kept stock (not in r8): $b"
      kept=$((kept + 1))
    fi
  done < <(/usr/bin/find "$WORK/mnt" -name '*.ko' -print0)
  echo "$name: replaced=$replaced kept=$kept"
  sudo sync
  sudo umount "$WORK/mnt"
  e2fsck -f -y "$img" >/dev/null 2>&1 || true
  resize2fs -M "$img" >/dev/null 2>&1
  e2fsck -f -n "$img" >/dev/null 2>&1 && echo "$name ext4 fsck: CLEAN"
}

pack_dlkm vendor_dlkm
pack_dlkm system_dlkm

cp "$PROJ/pack-base/vbmeta.img" "$WORK/out/vbmeta.img"
( cd "$WORK/out" && sha256sum boot.img vendor_kernel_boot.img vendor_dlkm.img system_dlkm.img vbmeta.img > SHA256SUMS )
echo "=== DONE ==="
ls -lh "$WORK/out"
cat "$WORK/out/SHA256SUMS"
