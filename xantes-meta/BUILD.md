# Build Recipe — Pixel 7 (`panther`), Linux `6.12.93-xantes`

Reproducible build & repack recipe for the unlocked full-module **`6.12.93-xantes`** kernel (`Image` + all 342 `.ko` modules).

## 1. Source Tree & Toolchain

| Item | Value |
| --- | --- |
| Source tree | `$KSRC` (this repository, branch `xantes-6.12`) |
| `KernelSU-Next` | `pershoot/KernelSU-Next` (`dev-susfs-selinux_hide` @ `321916d5`) + `xantes-meta/patches/*.patch` |
| Build output | `$HOME/.kbuild/xantes-out` |
| Compiler | AOSP/YAAP Clang (`LLVM=1 LLVM_IAS=1`) |
| Base images | `$HOME/.kbuild/pack-base/` (`boot.img`, `vendor_kernel_boot.img`, `vendor_dlkm.img`, `system_dlkm.img`, `vbmeta.img`, `dtbo.img`) |

> Keep build paths space-free (`$HOME/.kbuild/`); Linux Kbuild breaks on spaces in `O=` / `srctree`.

If setting up `KernelSU-Next/` fresh at commit `321916d5`:
```bash
git clone -b dev-susfs-selinux_hide https://github.com/pershoot/KernelSU-Next KernelSU-Next
git -C KernelSU-Next checkout 321916d5
git -C KernelSU-Next apply ../xantes-meta/patches/0001-sucompat-fix-struct-cred-refcount-leak-in-ksu_handle.patch
git -C KernelSU-Next apply ../xantes-meta/patches/0002-kernelsu-next-6.12-sepolicy-and-uapi5.patch
```

## 2. Configure & Build

```bash
KSRC="$HOME/Projects/androidGibberish/xantes-kernel-panther"
KOUT="$HOME/.kbuild/xantes-out"

mkdir -p "$KOUT"
cp "$KSRC/xantes-meta/config/xantes-6.12.93.config" "$KOUT/.config"

# Full build (Image + all 342 modules):
make -C "$KSRC" O="$KOUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 -j$(nproc) olddefconfig modules_prepare
make -C "$KSRC" O="$KOUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 -j4 Image modules

# Compress Image to legacy LZ4 (magic 02 21 4c 18, max 19,898,368 B):
lz4 -l -12 --favor-decSpeed -f \
  "$KOUT/arch/arm64/boot/Image" \
  "$KOUT/arch/arm64/boot/Image.legacy.lz4"
```

> Never build individual `.ko` targets standalone (`modpost` misses `zsmalloc`/core symbols); always run `make modules`.

## 3. Repack All Flashable Images

1. Strip all 342 built `.ko` modules with `llvm-strip --strip-debug`.
2. Splice `Image.legacy.lz4` into `pack-base/boot.img` via [splice-keep-tail.py](file:///home/tav/Projects/androidGibberish/xantes-kernel-panther/xantes-meta/build/splice-keep-tail.py) (preserving the AVB tail from `19902464`).
3. Replace all `188/188` `.ko` modules in `pack-base/vendor_kernel_boot.img` ramdisk via `magiskboot` + `cpio`.
4. Replace `341/342` `.ko` modules in `pack-base/vendor_dlkm.img` and `98/99` `.ko` modules in `pack-base/system_dlkm.img` (preserving `0644`, `0:0`, and `security.selinux` xattrs via `debugfs` or loop mount; stock `rust_binder.ko` is kept), resize with `resize2fs -M`, and verify `e2fsck -f -n` clean.

## 4. Flash

```bash
# 1. Verify checksums
sha256sum -c SHA256SUMS

# 2. Bootloader stage
adb reboot bootloader
fastboot flash --disable-verity --disable-verification vbmeta_a vbmeta.img
fastboot flash boot_a boot.img
fastboot flash vendor_kernel_boot_a vendor_kernel_boot.img
fastboot reboot fastboot

# 3. Userspace fastbootd (or OrangeFox recovery ADB via lptools map + dd)
fastboot flash vendor_dlkm_a vendor_dlkm.img
fastboot flash system_dlkm_a system_dlkm.img
fastboot reboot
```

## 5. Key Config & Architectural Invariants
- Keep `CONFIG_LOCALVERSION="-xantes"`, `CONFIG_SCHED_DEBUG=y` (`vh_sched` requires `sched_feat_keys`), `CONFIG_SCHEDSTATS=n`.
- Keep `CONFIG_SCHED_CASS=y` paired with `SCHED_FEAT(DELAY_DEQUEUE, false)` in `kernel/sched/features.h` (prevents stale `util_est` accumulation).
- Keep `CONFIG_CPU_IDLE_GOV_TEO=y` (`CONFIG_CPU_IDLE_GOV_MENU=n`), `PM_QOS_REQ_AFFINE_IRQ=y` (`cpu_latency_qos_remove_request()` before `free_irq()`).
- Keep `CONFIG_GOOGLE_EH_DCMD_STATUS_IN_MEMORY=y`, `CONFIG_ZRAM_BACKEND_LZ77EH=y`, and `CONFIG_S2MPU_PASSTHROUGH=m`.
- Keep `CONFIG_IRQ_SBALANCE=y` (`POLL_MSEC=250`, `THRESH=250`, `EXCLUDE_CPUS="6-7"`), `CONFIG_MALI_GATOR_SUPPORT=n`, and `CONFIG_HIBERNATION=n`.
- Keep `KERNEL_SU_UAPI_VERSION = 5` in `KernelSU-Next/uapi/supercall.h` for `ksud 3.4.2` (`uapi: 5`) compatibility.
