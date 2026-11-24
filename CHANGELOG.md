# Changelog

All notable changes to Erabous Kernel. A section is added automatically for every release
(from the commits since the previous one); write your own `## [vX.Y.Z]` section first and it is used as written.

## [v1.0.0] - 2026-11-24

- First Erabous Kernel release for miatoll (`curtana`, `joyeuse`, `excalibur`, `gram`), Android 11 - 17
- SukiSU-Nova + SUSFS + KPM, built into the kernel
- New AnyKernel3 installer: timestamped and checksummed backup of `boot` and `dtbo` (only inside `Erabous-Backup/`), `RESTORE.txt`, install log, last 5 backups kept
- CI is manual-only and every successful run publishes a release with the zip, SHA-256 checksums, the matching SukiSU-Nova manager APK, and both the kernel and manager changelogs
- Redesigned README with linked badges, backup/restore guide and troubleshooting
