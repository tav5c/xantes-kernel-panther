# Xantes Kernel — Pixel 7 (`panther` / `gs201`)

Unlocked full-module **Linux 6.12.93** kernel (`6.12.93-xantes`) for **Pixel 7 (`panther`)** on Android 17 (crDroid 17 / YAAP 17 base), with KernelSU Next + SUSFS.

## Highlights
- **`uname -r`:** `6.12.93-xantes` (`Image` + all 342 `.ko` modules built cleanly from source, ThinLTO).
- **Hardware ZRAM (`lz77eh` / Emerald Hill):** Restored `s2mpu_eh@17040000` passthrough post-suspend + `eh_sync` / `fault_until` / IRQ-affined `PM_QOS` + `zcomp` stack optimization (`3.33×` raw ratio observed, zero post-suspend lockups).
- **Scheduling, Idle & Block I/O:** EEVDF `NO_DELAY_DEQUEUE` (`CONFIG_SCHED_CASS`), 16 ms PELT half-life, tuned `schedutil` (with `sched_pixel` selectable when `vh_sched` is loaded), `teo` cpuidle, **ADIOS 3.3.0** built-in alongside `kyber` / `mq-deadline` / `bfq`, Sultan `CONFIG_IRQ_SBALANCE` (excluding Prime CPUs `6–7`), `bcm4389` `dhd_dpc` affinity (`0x3f`), and `v7.4-rc4` / `6.12.94–119` stability fixes.
- **Root, Network & Storage:** KernelSU Next `v3.4.2` (`sucompat` cred refcount fix, UAPI v5 compat), SuSFS `v2.3.0`, Hybrid Mount VFS, `bbr3` default + `fq_codel`/`cake`, `i2c-exynos5` PM fix, `cpif` `tpmon` boost block, and `libperfmgr` noise suppression.
- **Verified Stability:** `11h 07m+` / `1190` deep-suspend baseline + `4h 21m` / `515` deep-suspend ADIOS 3.3.0 soak (`failed_prepare = 0`, `failed_resume = 0`, zero faults).

## Release Assets
All 6 canonical partition images (`boot.img`, `vendor_kernel_boot.img`, `vendor_dlkm.img`, `system_dlkm.img`, `vbmeta.img`, `dtbo.img`) + `SHA256SUMS` are attached to the GitHub Release (not committed to git).
