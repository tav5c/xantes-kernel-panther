# STATE — 2026-11-27 (FROZEN: `6.12.93-xantes`)

Device: Pixel 7 `panther` (`28051FDH2003H3`), **crDroid 17** (`CP2A.260605.016`), slot `_a`.
Running: **`6.12.93-xantes` (`#6`)**, branch `xantes`, tag **`6.12.93-xantes`** (`0d58ab348`), known-good tag `xantes-known-good` (`287eb0c8d`).
Release images: `images/` (canonical 6-partition set + `SHA256SUMS`).

## Verified final soak (`0d58ab348`, 2026-11-27 15:53 CET)
- **Uptime & deep sleep:** `10h 42m`, **`suspend_success: 594`**, 0 reboots, 0 `eh:` / `s2mpu` / `SError` faults (including post-sleep camera + video recording check).
- **`[lz77eh]` ZRAM:** `2.20 GB → 807 MB` (**`2.79×`**, ~1.41 GB RAM saved) with `backing_dev: /dev/block/loop48` intact.
- **Memory & slab:** `MemTotal` 7.45 GB, `MemAvailable` **3.21 GB**, `SUnreclaim` **332 MB**, `PSI` **0.00%**, **`cred`** dead flat at **`1,625` active / `94` slabs** (no leak).
- **IRQ & Wi-Fi:** `[sbalanced]` active (`30s` total CPU over 10h 42m, <0.08%), `mali`/`ufshcd`/`dhdpcie`/`drmdsim` balanced across A76 CPUs 4–5 (`0` on X1 6–7); `dhd_dpc` affinity mask confirmed **`3f`** (CPUs 0–5).

## Changelog (r8 → r10-final)

### r8 (2026-11-25) — Unlocked full-module bringup on crDroid 17
- Moved `tree` and `out` to `/home/tav/.kbuild/` (space-free); built unlocked ThinLTO `Image` + all 342 `.ko`s in-tree.
- Confirmed exact Mali DDK match (`1.5 Valhall-"r54p3-00eac0"`) between crDroid 17 and YAAP 17; booted cleanly with YAAP 17 `dtbo.img` + repacked 6-partition set (+175 MB usable RAM, 0 SELinux AVC denials).

### r9 (2026-11-25, `020e572b5`) — Hybrid Mount VFS, `lz77eh`, `lz4hc`, fixes
- Ported in-kernel `CONFIG_HYBRIDMOUNT=y` (`fs/hybridmount/`) from `6.1.190` `0291f4473`.
- Added synchronous Emerald Hill `lz77eh` backend (`eh_compress_page_sync()` + `backend_lz77eh.c`) + `CONFIG_ZRAM_BACKEND_LZ4HC=y`.
- Ported `i2c-exynos5.c` clock-balance fix and Espada v4 uclamp bucket-leak (`2f37c06cf`, `c98b2cc19`) + `sugov_start()` (`2bd4d2106`) fixes.

### r10 → r10-final (2026-11-25 → 2026-11-27, `0d58ab348`)
- Ported Espada v4 16 ms PELT half-life (`sched_pelt_multiplier=2`) and set `CONFIG_SCHEDSTATS=n` (`SCHED_DEBUG=y` kept for `vh_sched`).
- Reverted `ca885a08a` (`f_fs.c` `ffs_ep0_open` ↔ `functionfs_unbind` AB-BA USB/ADB deadlock).
- **`74c2e6ecb` / `4a053d9` (`KernelSU-Next`):** Fixed `struct cred` refcount leak in `sucompat.c:128` (`get_current_cred()` → `current_cred()`), eliminating the recurring `SUnreclaim` / `cred` RAM leak.
- **`4d3ca9051`:** Applied `lz77eh-fix2-diagnostic.patch` (`cntvct_el0` + spin cap, bounded `eh_clear_cintr_status()`, `dump_regs=0`, 2s compress `fault_until`), enabled `CONFIG_GOOGLE_EH_DCMD_STATUS_IN_MEMORY=y`, and fixed `i2c-exynos5.c:1027` `pm_runtime_put_noidle()` PM leak.
- **`b175dbf1e`:** Ported Sultan's `CONFIG_IRQ_SBALANCE=y` to 6.12.93 (`POLL_MSEC=250`, `THRESH=250`, `EXCLUDE_CPUS="6-7"`, CASS-safe capacity guard).
- **`287eb0c8d`:** Fixed `lz77eh` post-suspend hard lockup root cause in `s2mpu-passthrough.c` — `gs201-s2mpu.dtsi` defines `s2mpu_eh@17040000` with neither `power-domains` nor `always-on`, so it was skipped at probe and left blocking all EH DMA after deep sleep on battery. Matched `s2mpu_eh` so `resume_early()` restores `NS_CTRL0=0`.
- **`0d58ab348` (final polish):** Per-slot cache-line-aligned `struct eh_dcmd_status_slot` (`decompr_status[8]`), `fault_until` re-check inside `fifo_prod_lock`, `serialize_decomp` `0444`, `bcm4389` `-DCUSTOM_DPC_CPUMASK=0x3f` (CPUs 0–5), and `s2mpu_eh` resume comment.

## Status
**Frozen.** Only revisit if a new issue appears or a future Android/ROM update requires a kernel rebase.
