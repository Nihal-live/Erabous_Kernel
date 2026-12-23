# 🌙 Erabous Kernel — Performance & Battery Session Notes

**Date:** 24 December 2026  
**Branch:** `erabous-perf-tweaks`  
**Device:** Xiaomi `miatoll` (atoll / SM7125, Redmi Note 9 Pro Max `excalibur`)  
**Test base:** last flashed successful build before this batch was `a91fa9471`; final documentation/diagnostic batch is `99aba2c2d`.

> These notes are a gentle, human-readable record of the session: what changed, why it changed, what was measured, and what was deliberately left out. They are meant to help the next maintainer avoid re-discovering the same dead ends. 🌱

---

## 🗺️ Commit Map (this session)

| Commit | What it does | Why |
|---|---|---|
| `838e3eeb3` | blk-mq for SCSI/UFS + mq-deadline / Kyber / BFQ | Make modern I/O schedulers actually usable on UFS |
| `e73a1c4a2` | `CONFIG_SCHED_WALT=y` | QTI window-based load tracking for EAS |
| `1c850ef85` | `CONFIG_SCHED_CORE_CTL=y` | Atoll big-core isolation while idle / light load |
| `5c6c8dd89` | schedutil per-policy `hispeed_freq` / `hispeed_load` | Smooth UI ramp without early Gold jumps |
| `50a65abb0` + `b14340b09` + `40d807e28` | MADVISE THP + 4.14 API fixes | Opt-in 2 MB pages with stock 4.14 compatibility |
| `9951644fc` | zRAM dedup (`use_dedup`, `mm_stat` stats) | Share duplicate compressed pages |
| `3f5d2cbd3` + `a9d301105` | AW8624 surya-style gain floor + `min_on_ms` + selftests | Stronger, cleaner, runtime-tunable haptics |
| `ed6cbb7be` | `CONFIG_TRACE_GPU_MEM=y` | GPU memory accounting for Android BPF |
| `a91fa9471` | KGSL timeline + `GPU_AUX_COMMAND` + timeline syncpoints | Modern GPU sync path for RenderEngine/Vulkan |
| `99aba2c2d` | `CONFIG_DEBUG_FS=y` + `CONFIG_KSM=y` | Suspend diagnostics + lightweight page dedup |

---

## 🚀 KGSL Backport (msm-4.19 → 4.14)

**What was ported**

- New `drivers/gpu/msm/kgsl_timeline.c` / `kgsl_timeline.h`:
  - software timeline objects with `dma_fence` backing
  - `IOCTL_KGSL_TIMELINE_CREATE`, `WAIT`, `QUERY`, `SIGNAL`, `FENCE_GET`, `DESTROY`
- `IOCTL_KGSL_GPU_AUX_COMMAND` for timeline signal aux commands
- `KGSL_CMD_SYNCPOINT_TYPE_TIMELINE` support in command syncpoints
- Dispatcher retirement of timeline aux objects (`adreno_dispatch.c`)
- Compat ioctl registrations and UAPI definitions (`0x57`–`0x5D`)
- 🛡️ `numsyncs > KGSL_MAX_SYNCPOINTS` bounds check included (CVE-2023-33106)

**Why it matters**

Modern Android graphics stacks (RenderEngine blur paths, newer Vulkan userspace) can use timeline fences and AUX commands for lower-overhead GPU synchronization. On this older tree the change is additive: existing ABI and paths stay intact, so there is no downside if userspace does not use the new ioctls yet.

**Verification**

- ✅ Build succeeded (CI `51439647341`), flashed as `a91fa9471`.
- ✅ Clean boot: 0 `WARNING`/`BUG`/`Oops`/`Call trace`/`panic`/`SError`, empty pstore, no new tombstones.
- ✅ KGSL/GPU: no fault, hang, timeout or recovery logs; Adreno GLES/Vulkan initialized normally.
- ✅ GPU usage history (devfreq `trans_stat`, ~5 min mixed use):

| GPU frequency | Time | Share |
|---|---|---|
| 750 MHz | 172.6 s | 57.9% |
| 650 MHz | 6.4 s | 2.1% |
| 565 MHz | 15.5 s | 5.2% |
| 430 MHz | 2.1 s | 0.7% |
| 355 MHz | 2.1 s | 0.7% |
| 267 MHz | 99.4 s | 33.4% |

Idle settles at 267–355 MHz and boosts to 750 MHz under load. `reset_count` is the normal GPU start/power-collapse counter (not fault resets); fault logs and hang interrupt status were 0.

---

## 🎨 GPU Memory Tracepoint

- Enabled `CONFIG_TRACE_GPU_MEM=y`.
- The matching hooks in `drivers/gpu/msm/kgsl_device.h` already existed: they update per-process and global `gpu_mem_total` and emit `trace_gpu_mem_total` for Android's BPF GPU memory accounting.
- `CONFIG_DEBUG_FS` is now enabled too, so KGSL debugfs and suspend/wakeup diagnostics are available for future inspection.

---

## 🧠 zRAM Deduplication

**What changed**

- Wired `mm/zram/zram_dedup.c` into zRAM; added `use_dedup` sysfs, dedup stats in `mm_stat`, and `CONFIG_ZRAM_DEDUP=y`.

**Measured on device**

- `orig_data_size`: ~1.17 GB
- `compr_data_size`: ~282 MB
- `mem_used_total`: ~339 MB
- `dedup_saved`: ~51 MB
- `dedup_meta`: ~10 MB

**Reasoning:** dedup costs ~10 MiB of metadata but avoids ~51 MiB of duplicated compressed pages — a net win of roughly 40 MiB. zRAM size stays 4 GiB as a cap; it only consumes physical RAM as pages are actually swapped (~339 MiB observed), so lowering the cap was not needed and would risk killing apps earlier.

---

## 🎛️ AW8624 Haptics

**What changed**

- Replaced the old tier curve (`0x44` / `0x6C` / `0x74`) with a surya-inspired mapping:
  - weakest non-zero request starts at `gain_floor` (`0x40`, half gain)
  - linear ramp to full scale (`0x80`) at MEDIUM magnitude and above
  - stock DT waveforms untouched (click remains 40 ms `wf_0`)
- Runtime sysfs entries under `/sys/bus/i2c/devices/1-005a/`:
  - `gain_floor` — `0..0x80`, default `0x40`
  - `min_on_ms` — `0..250`, default `25` (minimum timed loop pulse)
- Updated selftests (`tools/testing/selftests/aw8624/run.py`) cover the new curve, voltage compensation, and both tunables.

**Why**

Live testing showed 15 ms pulses felt too short and `0xFF` overdrive felt weak/noisy; stock `MEDIUM` at full `0x80` with the clean stock waveform felt right. Full-scale gain compresses naturally at low battery voltage via existing vbat compensation; no overdrive is used.

**Notes**

- Earlier experimental waveform remaps and gain-tier test commits were fully reverted; only the clean surya-style mapping remains.
- The test build `a9d301105` booted with `gain_floor=0x40`, `min_on_ms=25`, and `DATDBG 0x3b=0x80` after a click.

---

## 📶 WiFi & Network Tuning (Device-Side Module)

The kernel WiFi stack (`qcacld-3.0`) already had good defaults, and the AP in testing was 2.4 GHz WPA2-PSK 40 MHz 2x2 802.11n at the max 300 Mbps link rate. Auth itself was fast (~227 ms total from connect start to completed). We therefore kept kernel changes out and added a small KernelSU module:

`/data/adb/modules/wifi_tune/service.sh`

- Keeps `iw dev wlan0 set power_save off`
- Disables WiFi scan throttling (`wifi_scan_throttle_enabled=0`) for faster discovery/reconnect
- Applies low-latency TCP sysctls:
  - `tcp_congestion_control=bbr`
  - `default_qdisc=fq_codel`
  - `tcp_fastopen=3`
  - `tcp_slow_start_after_idle=0`
  - `tcp_notsent_lowat=131072`
  - `tcp_tw_reuse=1`
  - `tcp_ecn=1`, `tcp_sack=1`, `tcp_window_scaling=1`

> 🧹 This is a userspace/root module, not a kernel commit. It can be removed by deleting the module folder if a future ROM already applies equivalent tuning.

---

## ⚡ Boot Animation & Boot Time

- A temporary `disable_bootanim` module was created to test skipping the boot animation via `debug.sf.nobootanimation=1`. It cut the visual boot, but the user preferred the normal animation, so the module was removed and the property reset to 0.
- Boot timing analysis showed the kernel itself reaches `init` in ~2.4 s; most boot time is Android userspace (bootanim ~21.5 s, boot-completed receivers ~44 s). No unsafe kernel-side boot hacks were added.

---

## 🌙 Deep Sleep Notes

**What we observed**

- `/sys/power/state` = `freeze mem off`; `CONFIG_SUSPEND=y` + `CONFIG_PM_SLEEP=y` present; `system_suspend` service running; Doze (`mDeepEnabled=true`).
- During a brief screen-off window (~17 s) `/sys/power/suspend_stats` recorded **22 successful suspend cycles** and 1 failed attempt (`errno=-16`, `EBUSY`, empty last_failed_dev — a wakeup racing suspend, not a driver crash). Deep sleep therefore works at the kernel/ROM level.
- The phone woke when the power button was pressed by the user; wake-lock source testing was explicitly deferred.
- Historical `batterystats --history` aborts (accumulated across earlier usage) show common pending sources:
  - `IPA_CLIENT_APPS_LAN_CONS` (mobile data/IPA path)
  - `tx_swr_ctrl` (SoundWire TX audio)
  - `userspace-abort`, `alarmtimer`, `NETLINK`, `timerfd`
  - occasional `icnss` suspend timeout (`-110`) and `fp_wakelock`

**ROM requirements for deep sleep**

1. Kernel: `CONFIG_SUSPEND=y`, `CONFIG_PM_SLEEP=y`, CPU idle/LPM + always-on/RPMh drivers — all present.
2. Android: `system_suspend` service running and writing `mem` to `/sys/power/state` — present.
3. No active userspace partial wakelocks or kernel wakeup sources (apps, Termux service wake locks, WiFi/icnss, Bluetooth, modem/IPA, SoundWire audio, fingerprint, sensors, alarmtimer).
4. ROM/framework: Doze/DeviceIdle enabled, no “stay awake while charging” forcing display on, no init/service holding wakelocks, vendor HALs releasing wake locks on screen off.
5. Matching vendor firmware/blobs so WiFi/audio/modem/fingerprint suspend callbacks complete instead of timing out.

**What we enabled to diagnose further**

- `CONFIG_DEBUG_FS=y` so `/sys/kernel/debug/wakeup_sources` and suspend debugfs are available on the next test cycle.
- The tree also already carries the selective **Wakelock Blocker** (`CONFIG_WAKELOCK_BLOCKER=y`) for future targeted experiments.

---

## 🌱 What We Intentionally Did **Not** Do (and Why)

These are also documented directly in `arch/arm64/configs/vendor/xiaomi/miatoll_defconfig`:

- 🚫 **F2FS ATGC (Age-Threshold GC):** the newer patch depends on F2FS in-memory curseg / pinned-segment infrastructure absent from this 4.14 tree and does not apply cleanly.
- 🚫 **UFS HPB (Host Performance Booster):** no HPB driver exists in this 4.14 UFS stack, and atoll hardware/stock does not enable it; support is unverified and the port would be high risk.
- 🚫 **UKSM:** not present in this tree; standard **KSM** is enabled instead for MADV_MERGEABLE pages only, avoiding a large out-of-tree scanner.
- 🚫 **SCHED_BORE / SCHED_CASS:** the CI verify gate requires both off for QTI EAS / AOSP responsiveness and MM stability. BORE was tried once and reverted at verify; CASS was not attempted.
- ⏸️ **Deep-sleep wake-lock test:** deferred by request; diagnostics are now available.
- ⏸️ **PhonePe root-detection / self-exit:** paused userspace investigation; untouched.

---

## 🧪 Final Diagnostic/Config Batch (`99aba2c2d`)

- `CONFIG_DEBUG_FS=y` — wakeup sources, suspend stats, KGSL/UFS debugfs.
- `CONFIG_KSM=y` — safe in-tree page dedup for madvised pages.
- No functional driver changes in this batch; comments added to the defconfig explain every included/excluded feature and the reasoning above.
- CI run: `51444262982`.

---

## 💚 Closing Note

All requested kernel-side porting for this session is complete. The tree is left in a clean, buildable state with every change explained, measured where possible, and reversibility in mind. Thank you for testing along the way — take care of the phone and the battery. 🌿
