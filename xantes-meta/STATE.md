# STATE — 2026-11-30 (`6.12.93-xantes`)

Device: Pixel 7 `panther` (`28051FDH2003H3`), **crDroid 17** (`CP3A.261005.002.A1` / Android 17), slot `_a`.  
Release target: **`6.12.93-xantes`**, branch `xantes-6.12`.

## Pre-Release Soak Summary (`2026-11-29` → `2026-11-30`)
- **Uptime & deep sleep:** **`11h 07m+`**, **`suspend_stats/success = 1190`**, `failed_prepare = 0`, `failed_resume = 0`, 0 kernel `BUG`/`Oops`/`WARNING`/`UBSAN`/`free_irq` warnings in `dmesg`, 0 runtime crashes.
- **ADIOS 3.3.0 UFS soak (`2026-11-30`):** `4h 21m` (`15690.76s`) uptime (~`2h 19m` suspended, `suspend_stats/success = 515`, `failed_prepare = 0`, `failed_resume = 0`), active `[adios]` on `sda`–`sde` (`read_ahead_kb = 128`, `global_latency_window = 12000000`, `batch_limit_write = 48`), `[lz77eh]` ZRAM at `3.33×` raw (`3.25×` net), `2.4%/h` screen-off drain on cellular data, `0` kernel warnings/errors or runtime crashes.
- **`[lz77eh]` ZRAM + PM QoS:** Emerald Hill hardware compressor (`8` dcmd slots) paired with `PM_QOS_REQ_AFFINE_IRQ` keeping the compression IRQ CPU out of deep idle during active batches + `zcomp` on-stack traversal optimization.
- **CPUFreq & Idle:** `schedutil` (with 20% OPP step-down rounding, `sugov_hold_freq() = false`, FIE scale-up, in-flight amend, and guarded `!IS_ENABLED(CONFIG_VH_SCHED)` `sched_pixel` fallback so `sched_pixel` remains selectable when `vh_sched` is loaded) + `teo` cpuidle (`CONFIG_CPU_IDLE_GOV_MENU=n`, TEO intercept/fast-idle + disabled-state skip).
- **Root & Userspace:** `KernelSU-Next v3.4.2` (`ksud` UAPI v5 compat, `su -V = 33355`), `SuSFS v2.3.0`, `libperfmgr` `/dev/null` spoof + `logdw` socket suppression (`0` `libperfmgr` logcat lines), `xantes-engine` verified active.

## Changelog (`2026-11-29` → `2026-11-30` Series)
- **`sched/fair` & `cpufreq/schedutil`:** Ported `NO_DELAY_DEQUEUE` (under `CONFIG_SCHED_CASS`), `util_est` EWMA reset + post-PELT order, `cpu_util()` runnable contention, `sysctl_sched_migration_cost=0`, `CACHE_HOT_BUDDY=false`, `update_sd_pick_busiest` energy fix, `sugov_amend`, FIE scale-up, `sugov_hold_freq() = false`, 20% OPP rounding, `hook_order`, `dl_need_update`, `cpufreq_hotplug_suspend`, and mainline `v7.4-rc4` `pelt`/`cpuset_mutex`/`uclamp_validate` fixes.
- **`cpuidle` & `PM`:** `teo_intercepts`, `v7.4-rc4` disabled idle state skip, `__CPU_PM_CPU_IDLE_ENTER` macro cleanup, `wq_freeze`, `freezer_check`, `wakelocks_limit`, `sync_state_only`, and Sultan's per-CPU `PM_QOS_REQ_AFFINE_IRQ` + `cpuidle_wake_idle_cpus()`.
- **`irq` & `gs201` drivers:** `bcm4389`/`pl330`/`dit` `sbalance` coexistence, `i2c-exynos5` `IRQF_NOBALANCING`, `pcie-exynos-rc` ch0 affinity, `pinctrl-exynos` GPIO + per-pin wakeup EINT affinity, `lwis`, `mali_uid`, `dwc3-exynos-otg`, `bcm4389_key`, `aoc` + `mailbox-wc`, `edgetpu`/`gxp` `_unlocked` dma-buf, `panel_handoff`, `exynos-pd` `~GENPD_FLAG_ALWAYS_ON`, `eh` IRQ-affined PM QoS + clean teardown order before `free_irq()`, `focaltech/ft3658` IRQ + `PM_QOS` teardown order fix, `cpif` `tpmon` CPU/INT/MIF boost block, `max77779_charger` UBSAN shift fix.
- **`mm` / `fs` / `block` / `net`:** `workingset`, `percpu_noio`, `zram_wb`, `zcomp`, `blk_plug`, `blk_cgroup_punt`, **ADIOS 3.3.0** I/O scheduler (`block/adios.c`, `CONFIG_MQ_IOSCHED_ADIOS=y`, `CONFIG_MQ_IOSCHED_DEFAULT_ADIOS=n`, clean `block/Makefile` without out-of-tree DKMS targets), `pagewalk` `ACTION_SUBTREE` reset, `vma_uaf`, `shrinker`, `highatomic`, `contpte`, `filemap_miss` + fault-around guard, `vmstat_cpu_down`, `ncm_unbind`, `wq_chained`/`unbound`, `tmigr_livelock`, `ufs_devcmd`, `step_wise`, `futex`, `selinux_avc`, `af_unix_scm`, `libperfmgr` `/dev/null` + `logdw` block, and mainline `6.12.94–119` OOM/`aio`/`splice`/`tee`/`copy_file_range`/`fs_pin`/`ucount` fixes.
- **Config & build:** `CONFIG_MALI_GATOR_SUPPORT=n` (with trace guards in `mali_kbase_pm_driver.c`), `CONFIG_HIBERNATION=n`, `CONFIG_CPU_IDLE_GOV_MENU=n`, restored AOSP `vmlinux.lds.h`/`vmlinux.lds.S`, and clean `xantes-meta/patches/` for `KernelSU-Next`.

---

## Historical Baseline (`r8 → r10-final`, 2026-11-25 → 2026-11-27)
- **r8:** Unlocked full-module ThinLTO `Image` + 342 `.ko` build (`1.5 Valhall-"r54p3-00eac0"` Mali DDK match).
- **r9:** Ported `CONFIG_HYBRIDMOUNT=y`, `lz77eh` + `CONFIG_ZRAM_BACKEND_LZ4HC=y`, `i2c-exynos5` clock fix, uclamp bucket-leak & `sugov_start()` fixes.
- **r10 → r10-final (`0d58ab348`):** 16 ms PELT half-life, `CONFIG_SCHEDSTATS=n`, `sucompat.c` cred leak fix, `lz77eh` fix2 + `DCMD_STATUS_IN_MEMORY=y`, `CONFIG_IRQ_SBALANCE=y`, `s2mpu_eh@17040000` suspend/resume fix, and `bcm4389` `dhd_dpc` affinity `0x3f`.
