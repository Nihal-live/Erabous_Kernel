# 🌿 Erabous Kernel — Complete Port & Tweak List (`erabous-perf-tweaks`)

**Branch:** `erabous-perf-tweaks`  
**Base:** `a08be347d` (merged base)  
**Last updated:** 24 December 2026 — commit `5c9f3285b`

This file lists **everything** ported/added/disabled on this branch, including experiments that were reverted and candidates that were intentionally skipped. Every item has a short reason so future work stays clear and gentle. 💚

---

## ✅ Kept in the final tree

### ⚡ Performance, scheduling & GPU
| Feature / port | Commit(s) | Why it is here |
|---|---|---|
| Battery/power-user base defconfig tuning | `1da787d4f` | Starting point for battery + performance balance. |
| Extra CPUFreq governors (interactive/ondemand/conservative) | `408278da5` | Lets ROMs/power users choose; boot default later restored to schedutil. |
| Interactive governor 4.14 compile fix | `a9b66abdb` | Drops nonexistent `max_transition_latency` field. |
| **Adreno Idler** on `msm-adreno-tz` | `be496f206` (first try `0204f6c21` reverted/reapplied) | Keeps GPU at idle frequency longer for battery without breaking boost. |
| **adrenoboost** sysfs knob | `e014da086` | Optional GPU boost mode; default off, writable via KGSL devfreq sysfs. |
| **SIS_UTIL** idle CPU scan limiter (sched/fair) | `999fb7045` | Reduces wakeup scan cost for better efficiency. |
| **Wakelock Blocker** (selective wakeup blocker) | `21816119c`, `316720bae` | Optional root tool for deep-sleep experiments; not auto-blocking anything. |
| **SCHED_WALT** + QTI **core_ctl** | `e73a1c4a2`, `1c850ef85` | QTI window load tracking + atoll core isolation for battery/thermal. |
| **schedutil `hispeed_freq` / `hispeed_load`** per policy | `5c6c8dd89` | Cleaner UI ramp without early Gold jumps; ROM tunes little/big values. |
| **blk-mq for SCSI/UFS** + mq-deadline / Kyber / BFQ | `838e3eeb3` | Makes modern I/O schedulers actually usable on UFS. |
| **BBRv3** default congestion control + `fq_codel` | base/branch | Better latency/throughput on WiFi/mobile; already present in base config. |
| **KGSL timeline + `GPU_AUX_COMMAND` + timeline syncpoints** (msm-4.19 → 4.14) | `a91fa9471` | Modern GPU fence/AUX sync path for Android RenderEngine/Vulkan; includes `numsyncs` bounds check (CVE-2023-33106). |
| **`CONFIG_TRACE_GPU_MEM=y`** | `ed6cbb7be` | Reports per-process/global GPU memory to Android's `gpu_mem` BPF program. |

### 🧠 Memory & storage
| Feature / port | Commit(s) | Why it is here |
|---|---|---|
| **MGLRU** + watermarks + compaction tuning | base/branch | Already in tree; kept as core memory foundation. |
| **MADVISE THP** (opt-in 2 MB pages) + 4.14 API fixes | `50a65abb0`, `b14340b09`, `40d807e28` | Hugepage benefit only when apps opt in; 4.14 API compatibility fixed. |
| **zRAM zstd selectable** (lz4 stays default) | `dce690c4b` | Allows choosing zstd if desired without changing default. |
| **zRAM deduplication** (`use_dedup`, `mm_stat` stats) | `9951644fc` | Content-based sharing; measured ~10 MiB metadata saves ~51 MiB compressed pages. |
| **F2FS Rapid GC** (offline charging GC) | `f251c0fb3` | Background/charging garbage collection to reduce write amplification. |
| **KSM** (`CONFIG_KSM=y`) | `99aba2c2d` | Lightweight page dedup for `MADV_MERGEABLE` pages only. |
| **DEBUG_FS** (`CONFIG_DEBUG_FS=y`) | `99aba2c2d` | `/sys/kernel/debug/wakeup_sources` + KGSL/UFS debugfs for suspend diagnostics. |

### 📶 WiFi / network (device-side KernelSU module — not kernel)
| Item | Location | Why |
|---|---|---|
| WiFi/TCP tune module | `/data/adb/modules/wifi_tune/service.sh` | Keeps WiFi power save off, scan throttling off, and applies low-latency BBR/TCP sysctls. Removable without touching kernel. |

### 🎛️ Haptics
| Feature / port | Commit(s) | Why it is here |
|---|---|---|
| **AW8624 surya-style gain floor → full scale** + runtime `gain_floor` / `min_on_ms` sysfs + selftests | `3f5d2cbd3`, `a9d301105` | Tested stronger/cleaner click; stock DT waveforms preserved; tunable live without reflashing. |

### 🌿 Root / hiding / mount (kept intact from earlier work)
| Feature | Commit(s) | Notes |
|---|---|---|
| **NoMount v24 / Hybrid Mount v24** | `52c917dfb` (and kept after later experiments) | Preserved as required. |
| **SUSFS 4.14 backport + hook updates** | `05fd1a0d8` | Sus_path UID filter, sdcardfs lower-inode. |
| SukiSU-Nova built-in root stack | base/build | Kept intact. |

### 📚 Documentation
| Item | Commit(s) |
|---|---|
| Session notes, README/CHANGELOG reasoning, defconfig comments | `5c9f3285b` |
| This complete port list | `Documentation/ERABOUS_PORTS.md` |

---

## 🔁 Tried, tested, reverted (kept out of final tree)
| Experiment | Commit(s) | Why reverted |
|---|---|---|
| **Hybrid Mount VFS provider (hm1) replacement** | `65d0f3eca`, `e3dd98d58` → reverted `e3db0b226`, `90ab64578` | NoMount v24 + Hybrid Mount v24 kept for stability/compatibility. |
| **SCHED_BORE** | `bcf5b8817` → reverted `71cda2b6c` | Failed CI verify gate (must stay off for QTI EAS / AOSP responsiveness and MM stability). |
| **Adreno Idler boot default** | `3e670a563` | Restored schedutil boot default after trial; Adreno Idler itself kept. |
| **AW8624 tier gain test** | `a1a19fb46` → reverted `6ec706d02` | Superseded by tested surya-style `gain_floor` mapping. |
| **AW8624 Gboard-like gains test** | `930743fd8` → reverted `2acdce6e9` | Superseded / reverted after live tests. |
| **AW8624 Pixel-like 15 ms wf_9 remap test** | `34a7d9e7e` → reverted `b1cd2e19a` | 15 ms felt too short/weak; stock 40 ms waveform kept. |
| **Boot animation skip module** (`disable_bootanim`) | device-only, removed | User wanted normal boot animation restored; property reset to 0. |

---

## 🙅 Not ported / intentionally left out
| Candidate | Status | Reason |
|---|---|---|
| **SCHED_CASS** | Off | CI verify gate blocks; same QTI EAS/MM stability rule as BORE. |
| **F2FS ATGC (Age-Threshold GC)** | Not ported | Upstream patch depends on missing 4.14 F2FS in-memory curseg / pinned-segment infrastructure; does not apply cleanly. |
| **UFS HPB (Host Performance Booster)** | Not ported | No UFS HPB driver in this 4.14 tree; atoll UFS stack/stock doesn't enable it; hardware/firmware support unverified. |
| **UKSM** | Not ported | Not present in this tree; standard KSM enabled instead for low risk. |
| **Deep-sleep wake-lock test** | Deferred | User requested deferring; DEBUG_FS + Wakelock Blocker now available for later quiet test. |
| **PhonePe root-detection / self-exit investigation** | Paused | Userspace issue, intentionally paused. |
| **Additional WiFi kernel driver changes** | Not needed | AP was 2.4 GHz 11n 40 MHz 2x2 at max 300 Mbps; auth already ~227 ms. Network tuning handled by device module. |

---

## 📌 Note on final test batch
- `99aba2c2d` — adds `CONFIG_DEBUG_FS=y` and `CONFIG_KSM=y` (CI run `51444262982`).
- `5c9f3285b` — documentation/defconfig comments only; binary identical to `99aba2c2d` (Kconfig comments ignored).
