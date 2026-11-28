# Xantes Kernel — Pixel 7 (`panther` / `gs201`)

Unlocked full-module **Linux 6.12.93** kernel (`6.12.93-xantes`) for **Pixel 7 (`panther`)** on Android 17 (crDroid 17 / YAAP 17 base), with KernelSU Next + SUSFS.

## Highlights
- **`uname -r`:** `6.12.93-xantes` (`Image` + all 342 `.ko` modules built cleanly from source).
- **Hardware ZRAM (`lz77eh` / Emerald Hill):** Restored `s2mpu_eh@17040000` passthrough post-suspend + `eh_sync` / `fault_until` / cache-line-aligned descriptor fixes (`2.20 GB → 807 MB`, `2.79×` ratio, zero post-suspend lockups).
- **KernelSU Next `sucompat`:** Fixed `struct cred` refcount leak (`cred_jar` flat across 10h+ uptime).
- **Power & Scheduling:** Ported Sultan's `CONFIG_IRQ_SBALANCE` (excluding Prime CPUs `6–7`), pinned `bcm4389` `dhd_dpc` to Little+Mid (`0x3f`), fixed `i2c-exynos5` runtime PM usage/clock counts.
- **Verified Stability:** 10h 42m / 594 deep suspend cycles, 0 reboots, 0 faults.

## Release Assets
All 6 canonical partition images (`boot.img`, `init_boot.img`, `vendor_kernel_boot.img`, `vendor_dlkm.img`, `system_dlkm.img`, `vbmeta.img`) + `SHA256SUMS` are attached to the GitHub Release (not committed to git).
