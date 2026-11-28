# Build recipe — Pixel 7 (panther), Linux 6.12.93 (`6.12.93-xantes`)

Reproducible build & repack recipe for the unlocked full-module `6.12.93-xantes`
kernel (`Image` + all 342 `.ko` modules).

## 1. Source tree & toolchain

| Item | Value |
| --- | --- |
| Source tree | `/home/tav/.kbuild/yaap12-tree` (symlinked at `tree/`, branch `xantes`, tag `6.12.93-xantes` / `0d58ab348`) |
| Build output | `/home/tav/.kbuild/yaap12-out` (symlinked at `out/`) |
| Compiler | `/home/tav/tools/yaap-toolchain/bin/clang` (clang 19.0.1 r536225), `LLVM=1 LLVM_IAS=1` |
| Base images | `pack-base/` (stock YAAP 17 `boot.img`, `vendor_kernel_boot.img`, `vendor_dlkm.img`, `system_dlkm.img`, `vbmeta.img`) |

> Keep build paths space-free (`/home/tav/.kbuild/`); Linux Kbuild breaks on spaces in `O=` / `srctree`.

## 2. Configure & build

```bash
T612="/home/tav/.kbuild/yaap12-tree"
OUT="/home/tav/.kbuild/yaap12-out"

# If starting fresh from saved config:
mkdir -p "$OUT"
cp config/out_r10_final.config "$OUT/.config"

# Full build (Image + all 342 modules):
make -C "$T612" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 -j$(nproc) olddefconfig Image modules

# Compress Image to legacy LZ4 (magic 02 21 4c 18, max 19,898,368 B; -12 gives ~16.7 MB):
lz4 -l -12 --favor-decSpeed -f \
  "$OUT/arch/arm64/boot/Image" \
  "$OUT/arch/arm64/boot/Image.legacy.lz4"
```

> Never run `make drivers/block/zram/zram.ko` standalone (`modpost` misses `zsmalloc` symbols); always run incremental `make modules`.

## 3. Repack all flashable images

```bash
PROJ="/home/tav/Projects/androidGibberish/xantes-kernel-6.12"

bash "$PROJ/build/pack-r10.sh"
cp -v /home/tav/.kbuild/yaap12-r10-pack/out/{boot,vendor_kernel_boot,vendor_dlkm,system_dlkm,vbmeta}.img \
      /home/tav/.kbuild/yaap12-r10-pack/out/SHA256SUMS "$PROJ/images/"
```

`pack-r10.sh`:
1. Strips all 342 `.ko` modules with `llvm-strip --strip-debug`.
2. Splices `Image.legacy.lz4` into `pack-base/boot.img` via `build/splice-keep-tail.py` (preserving AVB tail).
3. Replaces all 188/188 `.ko`s in `vendor_kernel_boot.img` ramdisk via `magiskboot`.
4. Replaces 341/342 `.ko`s in `vendor_dlkm.img` and 98/99 `.ko`s in `system_dlkm.img` in-place on mounted ext4 (preserving SELinux xattrs; only unused `rust_binder.ko` stays stock) and verifies `e2fsck` clean.

## 4. Flash

```bash
IMG="/home/tav/Projects/androidGibberish/xantes-kernel-6.12/images"

# Bootloader:
adb reboot bootloader
fastboot flash --disable-verity --disable-verification vbmeta "$IMG/vbmeta.img"
fastboot flash dtbo "$IMG/dtbo.img"
fastboot flash boot "$IMG/boot.img"
fastboot flash vendor_kernel_boot "$IMG/vendor_kernel_boot.img"
fastboot reboot fastboot

# fastbootd (dynamic partitions):
fastboot flash vendor_dlkm "$IMG/vendor_dlkm.img"
fastboot flash system_dlkm "$IMG/system_dlkm.img"
fastboot reboot
```

*(If only `.ko` modules changed, skip `vbmeta`, `dtbo`, and `boot`.)*

## 5. Key config invariants
- Keep `CONFIG_SCHED_DEBUG=y` (`vh_sched/init.c:612` requires `sched_feat_keys`), `CONFIG_SCHEDSTATS=n`.
- Keep `CONFIG_CPU_FREQ_GOV_CONSERVATIVE=y` (used by userspace tuning module).
- Keep `CONFIG_GOOGLE_EH_DCMD_STATUS_IN_MEMORY=y`, `CONFIG_ZRAM_BACKEND_LZ77EH=y`, and `CONFIG_S2MPU_PASSTHROUGH=m` (with `s2mpu_eh` resume fix in `s2mpu-passthrough.c`).
- Keep `CONFIG_IRQ_SBALANCE=y` (`POLL_MSEC=250`, `THRESH=250`, `EXCLUDE_CPUS="6-7"`).
- Keep `CONFIG_SLAB_MERGE_DEFAULT=n` (`SLAB_BUCKETS` hardening + clean `/proc/slabinfo`).
