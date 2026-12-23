<div align="center">

# ⚡ Erabous Kernel

**Tuned. Stable. Honest.**

A stability-focused Linux kernel for Snapdragon 720G (`miatoll` / `SM7125`) —
built around real telemetry for sustained responsiveness, real multitasking
memory retention, cool thermals, deep-sleep efficiency and fast charging.
**No placebo tweaks.**

<!-- RELEASE_BADGE_START -->
<a href="https://github.com/Nihal-live/Erabous_Kernel/releases/tag/14.12.26"><img src="https://img.shields.io/badge/Latest%20Release-14.12.26-blue?style=flat-square&logo=github&logoColor=white" alt="Latest Release"></a>
<!-- RELEASE_BADGE_END -->
<a href="#supported-devices-miatoll"><img src="https://img.shields.io/badge/Android-11%20to%2017-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Android"></a>
<a href="https://github.com/Nihal-live/Erabous_Kernel/tree/main"><img src="https://img.shields.io/badge/Kernel-4.14.357-FCC624?style=flat-square&logo=linux&logoColor=white" alt="Kernel"></a>
<a href="#supported-devices-miatoll"><img src="https://img.shields.io/badge/SoC-SM7125%20(720G)-E4002B?style=flat-square&logo=qualcomm&logoColor=white" alt="SoC"></a>
<a href="https://github.com/Nihal-live/Erabous_Kernel"><img src="https://img.shields.io/badge/Source-Erabous__Kernel-181717?style=flat-square&logo=github&logoColor=white" alt="Source"></a>
<a href="https://github.com/Nihal-live/Erabous_Kernel/blob/main/CHANGELOG.md"><img src="https://img.shields.io/badge/Changelog-view-9cf?style=flat-square" alt="Changelog"></a>
<a href="https://github.com/Nihal-live/Erabous_Kernel/releases"><img src="https://img.shields.io/badge/All%20Releases-browse-blueviolet?style=flat-square" alt="All Releases"></a>
<br>
<a href="https://github.com/SukiSU-Nova/SukiSU-Nova"><img src="https://img.shields.io/badge/Root-SukiSU--Nova-8A2BE2?style=flat-square" alt="Root"></a>
<a href="https://gitlab.com/simonpunk/susfs4ksu"><img src="https://img.shields.io/badge/SUSFS-enabled-success?style=flat-square" alt="SUSFS"></a>
<a href="https://github.com/Neutron-Toolchains/clang-build-catalogue"><img src="https://img.shields.io/badge/Toolchain-Neutron%20Clang%20%2B%20Polly-informational?style=flat-square" alt="Toolchain"></a>
<a href="https://github.com/Nihal-live/Erabous_Kernel/blob/main/COPYING"><img src="https://img.shields.io/badge/License-GPLv2-orange?style=flat-square" alt="License"></a>

[**⬇ Download**](https://github.com/Nihal-live/Erabous_Kernel/releases) &nbsp;•&nbsp;
[**Devices**](#supported-devices-miatoll) &nbsp;•&nbsp;
[**Features**](#key-features-verified-in-source) &nbsp;•&nbsp;
[**Install**](#installation) &nbsp;•&nbsp;
[**Backup & Restore**](#backup--restore) &nbsp;•&nbsp;
[**Troubleshooting**](#troubleshooting) &nbsp;•&nbsp;
[**Build**](#building-from-source)

</div>

> [!NOTE]
> Every release page has the flashable zip, an optional **SukiSU-Nova Manager** APK, SHA-256 checksums and the per-version changelog.

---

## At a glance

| | |
|---|---|
| 🚀 **Smooth** | QTI EAS, 8 ms PELT, `HZ=300`, tuned `schedutil` + SchedTune |
| 🧠 **Multitasking** | MGLRU with working-set protection, 4 GiB LZ4 zRAM, early `kswapd` |
| 🌡️ **Cool** | Recalibrated `quiet-therm-step` thermals with staged CPU/GPU throttling |
| 🔋 **Battery** | Deep-sleep and charger IRQ/uevent storm fixes, TEO cpuidle |
| ⚡ **Charging** | PD / HVDCP 3.5 up to 33 W with PMIC thermal trips |
| 🔐 **Root** | SukiSU-Nova + SUSFS (inline hooks) |
| 💾 **Safe flashing** | Automatic verified backup of `boot` and `dtbo` |

---

## Supported Devices (`miatoll`)

Unified AnyKernel3 package for all Snapdragon 720G (`atoll`) variants running **Android 11 – 17**:

| Device | Codename |
|---|---|
| Redmi Note 9S | `curtana` |
| Redmi Note 9 Pro (Global) | `joyeuse` |
| Redmi Note 9 Pro Max | `excalibur` |
| POCO M2 Pro | `gram` |

### Test Environment
While the unified `miatoll` build supports all four variants above, all telemetry profiling and multi-cycle stability benchmarks are validated on:
* **Device:** Redmi Note 9 Pro Max (`excalibur`) — 6 GB RAM / 64 GB UFS
* **ROM & GApps:** Lunarisos-3.14-Gapps (Android 16).

---

## Kernel Base & Version Identity

* **True Kernel Source Base:** Linux `4.14.357` (Qualcomm `msm-4.14` / `atoll`) with targeted modern Linux 5.x/6.x subsystem backports (MGLRU, `BLK_WBT`, BBRv3, LZ4 v1.11, TEO cpuidle, SUSFS, etc.).
* **Reported `uname -r` (`5.15.207-Erabous-vX.Y.Z`):** Derived dynamically from `CONFIG_LOCALVERSION` under `CONFIG_FAKE_UNAME_5_15=y` in [`init/version.c`](init/version.c) so modern Android 15–17 ROMs, userspace tooling, and apps remain fully compatible.

---

## Key Features (Verified in Source)

### Performance, Scheduling & 60Hz Smoothness
* **QTI EAS (Kryo-465 Model) + 8ms PELT + `HZ=300`:** Balances snappy frame pacing with low power consumption, paired with `init`-protected WALT migration thresholds (`60%` up / `52%` down), `schedtune.prefer_idle = 1` on `foreground` for `SystemUI`/UI frame responsiveness, and in-kernel `CONFIG_CPUSET_ASSIST` isolating `background` (`0-2`) and `system-background` (`0-3`) while keeping `foreground`, `top-app`, and `camera-daemon` on `0-7`.
* **Direct `schedutil` Scaling & `SCHEDTUNE_BOOST_HOLD_ALL`:** Removes the 20% lower-OPP hysteresis in `get_next_freq()`, holds Gold frequencies smoothly with `30 ms` `down_rate_limit_us` (`20 ms` on Silver), clamps `stale_ns` to a 12 ms floor for 60Hz frame continuity, and retains SchedTune boost across brief UI/RenderThread sleeps.
* **Recalibrated `quiet-therm-step` Thermals:** Fixed `step_wise` multi-trip premature arming with cascading cooling-map lower bounds so each Gold/Silver stage triggers strictly at its threshold — 3-stage Gold CPU throttling (`45°C` -> `1996.8 MHz`, `47°C` -> `1708.8 MHz`, `50°C` emergency -> `1267.2 MHz`), `47°C`/`50°C` Silver scaling (`1516.8 MHz` -> `1248.0 MHz`), independent GPU trips (`46°C`/`48°C`/`50°C` -> `430 MHz`), tropical-friendly modem hysteresis (`2°C`), and a `49°C` hardware charging pause / USB bypass (`lvl 16`) to protect the battery under sustained extreme loads.

### Memory Management & Multitasking
* **Fixed Multi-Gen LRU (MGLRU) with Working-Set Protection:** Includes generation aging & memcg migration race fixes, `kswapd` full-to-high-watermark reclaim, and default `lru_gen/min_ttl_ms = 1000` to protect active foreground apps.
* **Widened Watermarks & Early `kswapd` Wakeup Cushion:** `WMARK_LOW` decoupled from `watermark_scale_factor` (`~35.8 MB` `LOW`, `~106.1 MB` `HIGH` on 6 GB devices) with `watermark_scale_factor` floor locked at `125` (`~70.4 MB` `kswapd` runway) and early `kswapd` wakeup at `~71 MB` to prevent premature `lmkd` low-watermark kills.
* **4 GiB `LZ4` zRAM & Budgeted Proactive Compaction:** Pure-kernel `4 GiB` `zram0` floor on 6+ GB variants paired with `vm.swappiness` capped cleanly at `60` (`kvzalloc` Binder buffers, `64 MiB` `reusable` `linux,cma`) and Deep-Sleep-safe budgeted proactive compaction (`vm.compaction_proactiveness = 40`, per-CPU `pcp` drain) to reduce buddy fragmentation and allocation stalls.

### Storage (`UFS 2.1` + `F2FS`)
* **Block Writeback Throttling (`CONFIG_BLK_WBT_SQ=y`):** Throttles heavy background buffered writes dynamically whenever interactive read/sync latency spikes, keeping messaging apps and SystemUI responsive under heavy file I/O.
* **Bounded Writeback Queue:** Caps `dirty_background_bytes` at `32 MiB`, `dirty_bytes` at `128 MiB`, `dirty_writeback_centisecs` at `200`, and clamps `dirty_expire_centisecs` (`200..500`) cleanly against legacy ROM `init.rc` overrides.
* **Flash-Tuned `deadline` I/O Scheduler:** `read_expire=100ms`, `write_expire=1500ms`, `writes_starved=4`, `fifo_batch=8`, and `front_merges=0`.

### Battery, Deep Sleep & Charging
* **Deep Sleep & Charger Stability Fixes:** Plugs unnecessary `charge_pump_master` / `smb1398` power-supply notifications when unplugged (`battery.c` & `smb1398-charger.c`) and rate-limits `sdam-sts` (`PULSE_SKIP_IRQ_BIT`) `usb_main_psy` uevents (`<= 1 Hz`) with `smblib_icl_change_work` deduplication (`smb5-lib.c`) to stop fast-charge taper IRQ/uevent storms while keeping QC/PD fast charging instant, alongside `TEO` tickless deep C-state fixes and `CONFIG_RCU_FAST_NO_HZ=y`.
* **Fast Charging:** Unlocked PD / HVDCP3.5 33W charging ceiling with calibrated PMIC charging thermal trips.

### Root, Networking & Extras
* **SukiSU-Nova + SUSFS:** Inline-hooked KernelSU (SukiSU-Nova) with full SUSFS hiding hooks for banking compatibility.
* **Networking:** `BBRv3` (`CONFIG_DEFAULT_BBR=y`) paired with `fq_codel` (`WESTWOOD` & `CUBIC` also built-in).
* **Display & Haptics:** KCAL color calibration (`CONFIG_DRM_MSM_KCAL_CTRL=y`) and a surya-inspired AW8624 strength mapping (`0x40` half-gain floor → `0x80` full scale at MEDIUM+, stock DT waveforms preserved, per-effect DT voltage calibration intact). Runtime tunables: `/sys/bus/i2c/devices/1-005a/gain_floor` and `min_on_ms`; 5s-cached `ram_vbat_comp` compensation and extended `stop_delay` polling remain.

---

## 🧪 Recent Session — 24 December 2026

A gentle, complete write-up with reasoning, measurements and trade-offs lives in [`Documentation/ERABOUS_SESSION_2026-12-24.md`](Documentation/ERABOUS_SESSION_2026-12-24.md). The full list of everything ported, reverted, or intentionally skipped on this branch is in [`Documentation/ERABOUS_PORTS.md`](Documentation/ERABOUS_PORTS.md).

- 🚀 **KGSL timeline + `GPU_AUX_COMMAND` + syncpoint timelines** backported from msm-4.19, including the `numsyncs` bounds check (CVE-2023-33106); GPU health checked clean.
- 🎨 **`CONFIG_TRACE_GPU_MEM`** enabled so Android's `gpu_mem` accounting can see per-process and global GPU memory.
- 🧠 **zRAM deduplication** verified on device: ~10 MiB metadata saved ~51 MiB of duplicate compressed pages (net win).
- 🎛️ **AW8624 haptics** moved to a tested half-gain-floor → full-scale curve with runtime `gain_floor` / `min_on_ms` entries and passing selftests.
- 🧪 **`CONFIG_DEBUG_FS` + `CONFIG_KSM`** added for suspend/wakeup diagnosis and lightweight page dedup; UKSM was not ported.
- 📶 **Device-side `wifi_tune` module** keeps WiFi power-save off, scan throttling off, and applies low-latency BBR/TCP sysctls (module only — no kernel ABI change).
- 🔋 **Deep sleep** actually works: a short screen-off test logged 23 suspend cycles; wake-lock testing is deferred for a later quiet test window.
- 🙅 **Not ported, with reasons in the defconfig:** F2FS ATGC (missing 4.14 infrastructure), UFS HPB (no driver / unverified support), UKSM (absent), and SCHED_BORE/CASS (CI verify gate requires off).

---

## Downloads & Releases

Every release version has its own dedicated release page containing the flashable kernel zip, matching **SukiSU-Nova Manager APK**, SHA-256 checksums, and per-version changelog:

* **All Releases (Per-Version):** 👉 **[GitHub Releases](https://github.com/Nihal-live/Erabous_Kernel/releases)**
* **SukiSU-Nova Manager APK:** attached to a release when you tick **release_manager_apk** (or paste a URL in **manager_apk_url**) while running the workflow.

Each release page's notes are assembled from two files, matched by version heading (`## [vX.Y.Z]`):
* **`CHANGELOG.md`** — this fork's own changes, shown first. A section is added automatically on every release from the commits since the previous one; a `## [vX.Y.Z]` section you write yourself is used as written.
* **`ORIGINAL_CHANGELOG.md`** — the upstream project's changelog, preserved and shown in a collapsible section underneath for credit/history.

Either file can be absent or missing that version's heading; the notes are built from whichever is present.

---

## Installation

1. Download `Erabous-Kernel-vX.Y.Z-miatoll-Nova.zip` (and the SukiSU-Nova manager APK, if attached) from the version's page under **[Releases](https://github.com/Nihal-live/Erabous_Kernel/releases)** (verify the SHA-256 checksums if desired).
2. Flash the kernel zip in a custom recovery (TWRP/OrangeFox) or a Kernel Flasher app (Franco Kernel Manager / Horizon Kernel Flasher).
   * The installer first saves a timestamped backup of your current `boot` and `dtbo` to `/sdcard/Erabous-Backup/<date-time>/`, with `SHA256SUMS`, a `RESTORE.txt` (exact `dd` commands) and the install log. Nothing is written to the root of internal storage, and the newest 5 backups are kept.
3. Reboot to system and install the **SukiSU-Nova Manager** to manage root access, modules, and SUSFS configuration.

---

## Backup & Restore

Every flash first saves your current images to `/sdcard/Erabous-Backup/<date-time>/` (`boot.img`, `dtbo.img`) together with `SHA256SUMS`, `RESTORE.txt` and the install log. The newest 5 sets are kept.

To go back, boot to recovery (or a root shell) and run the commands from that folder's `RESTORE.txt`, for example:

```bash
dd if=/sdcard/Erabous-Backup/<date-time>/boot.img of=/dev/block/by-name/boot
dd if=/sdcard/Erabous-Backup/<date-time>/dtbo.img of=/dev/block/by-name/dtbo
```

---

## Troubleshooting

<details>
<summary><b>Bootloop or black screen after flashing</b></summary>

Boot to recovery and restore the backup above, or flash your ROM's stock `boot.img`/`dtbo.img` again. Attach `install.log` from the backup folder when reporting an issue.
</details>

<details>
<summary><b>Root manager does not detect the kernel</b></summary>

Reboot once after flashing, then open the SukiSU-Nova Manager. If it still reports no kernel support, confirm `uname -r` shows `5.15.207-Erabous-vX.Y.Z`.
</details>

<details>
<summary><b>Modules do not apply after a restart</b></summary>

Reboot a second time and check the module list. If it persists, send the manager's bug report together with the release version.
</details>

---

## Disclaimer (DYOR)

> **Do Your Own Research — Flash at Your Own Risk.**  
> Custom kernels modify low-level hardware, memory, thermal, and power behavior. Although every release is tested thoroughly on `Redmi Note 9 Pro (6/64)` running `Infinity-X 4.1 Vanilla (Android 17) + BiTGApps Core`, you are responsible for verifying compatibility with your own ROM/setup and backing up your `boot`, `dtbo`, and important data before flashing. The maintainer assumes no liability for bootloops, data loss, hardware issues, or banking/Play Integrity changes.

---

## Building from Source

Erabous Kernel builds using LLVM / **Neutron Clang** with ThinLTO + Polly (`CONFIG_LLVM_POLLY=y`, no GNU binutils).

```bash
git clone --depth=1 https://github.com/Nihal-live/Erabous_Kernel.git -b main Erabous-Kernel
cd Erabous-Kernel
./build.sh
```

`build.sh` validates host prerequisites (`make`, `tar`, `zip`, `bc`, `bison`, `flex`, `zstd`, `curl`/`wget`), probes Polly support, clones SukiSU-Nova at the pinned commit, compiles `out/arch/arm64/boot/Image`, `cust-atoll-ab.dtb`, and `dtbo.img`, and packages `AnyKernel/Erabous-Kernel-vX.Y.Z-Nova-miatoll-<timestamp>.zip`.

---

## Credits & License

* Upstream kernel lineage: **Sixfaced** ([`NothingNormal`](https://github.com/NothingNormal) / `rkmandilwar-rgb`) & **BlackHole** (`kim_chi_96` / `arshad-jamil33`) — full git commit history preserved
* Linux Kernel contributors & Qualcomm CAF / LineageOS `msm-4.14` (`atoll` / `miatoll`) base
* [SukiSU-Ultra / SukiSU-Nova](https://github.com/SukiSU-Ultra/SukiSU-Ultra) & SUSFS contributors
* Neutron Toolchains, osm0sis (AnyKernel3), and upstream MGLRU / BBRv3 / BLK_WBT authors
* Licensed under the **GNU General Public License v2.0 (GPLv2)** — see [COPYING](COPYING).
