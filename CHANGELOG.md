# Changelog

All notable changes to Erabous Kernel. A section is added automatically for every release
(from the commits since the previous one); write your own `## [vX.Y.Z]` section first and it is used as written.

## [14.12.26] - 2026-12-14

- Release build

## [1.1.1] - 2026-12-11

- Add files via upload (c3a2e5b)
- Add files via upload (85311b8)
- Update README.md (01a661d)
- Update README.md (6bb7244)
- Add files via upload (ae78f44)
- Add files via upload (bc80c98)
- Add files via upload (ccaf07f)
- Add files via upload (cede1ad)
- Delete .github/workflows/build-kernel-skynet.yml (cc553f5)
- Fix indentation in build-kernel-skynet.yml (98987cb)
- Update build-kernel-skynet.yml (4378877)

## [v1.0.1] - 2026-11-30

- Add files via upload (0ec5203)
- Add files via upload (854abd8)
- Delete patches/build-kernel.yml (5848f65)
- Add files via upload (c9c750e)
- Add files via upload (c467aba)
- Create placeholder (db44083)
- Add files via upload (2b0335e)
- Add files via upload (d18f2c1)
- Add files via upload (55e1e71)
- Add files via upload (15d2adf)
- Add files via upload (9edfc91)
- Enable USB ACM and serial support in miatoll_defconfig (3f18032)
- Add files via upload (676faf0)
- Add files via upload (f20bbf1)
- Add placeholder file (0f7e0b7)

## [Unreleased]

#### 🔧 Changed
- **KPM disabled by default** (`CONFIG_KPM=n` in `miatoll_defconfig`). Builds no longer compile the KernelPatch wrapper stubs or inject the KernelPatch payload. Root and file-hiding (SukiSU-Nova + SUSFS) are unaffected. Release notes, the README badge/feature table, and CI's verify step now reflect this automatically instead of assuming KPM is always on.

## [v1.0.0] - 2026-11-24

The first public release of Erabous Kernel for the Xiaomi `miatoll` platform — a from-scratch build combining root, file-hiding, and in-kernel patching into a single, reproducible CI pipeline.

#### 🎉 Highlights
- First Erabous Kernel release for `miatoll` (`curtana`, `joyeuse`, `excalibur`, `gram`), supporting Android 11 through 17
- Root and hiding stack built directly into the kernel: **SukiSU-Nova + SUSFS + KPM**, no external patching step required after flashing

#### 📦 Installer
- New AnyKernel3 installer with a safer flashing flow:
  - Timestamped, checksummed backup of `boot` and `dtbo`, written only inside `Erabous-Backup/`
  - Auto-generated `RESTORE.txt` with step-by-step recovery instructions
  - Full install log written on every flash for easier troubleshooting
  - Automatic rotation keeping the last 5 backups, so storage use stays bounded

#### 🤖 CI / Release Pipeline
- CI is manual-only (deliberate, on-demand builds — no surprise publishes on every push)
- Every successful run automatically publishes a GitHub Release containing:
  - The kernel flashable zip
  - SHA-256 checksums for every published artifact
  - The matching SukiSU-Nova manager APK, pinned to the exact upstream commit the kernel was built against
  - Both the kernel's own changelog and the upstream manager's changelog, side by side

#### 📝 Documentation
- Redesigned README: linked release badges, a clearer backup/restore guide, and a dedicated troubleshooting section
