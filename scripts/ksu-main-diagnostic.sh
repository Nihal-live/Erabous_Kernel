#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Compile-only investigation of the reorganized SukiSU main driver.
# This disables this tree's SUSFS inline hooks and is NOT a functional port.
# Never ship or boot an image produced with this script.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${KSU_REPO:?KSU_REPO must be set}"
: "${KSU_REF:?KSU_REF must be set}"
config=arch/arm64/configs/vendor/xiaomi/miatoll_defconfig
if [[ ! -d KernelSU/.git ]]; then
    [[ ! -e KernelSU ]] || { echo 'Refusing to overwrite existing KernelSU directory' >&2; exit 1; }
    git init -q KernelSU
    git -C KernelSU remote add origin "$KSU_REPO"
    git -C KernelSU fetch -q --depth=1 origin "$KSU_REF"
    git -C KernelSU checkout -q --detach FETCH_HEAD
else
    [[ "$(git -C KernelSU remote get-url origin)" == "$KSU_REPO" ]] || {
        echo 'KernelSU origin differs from the requested source' >&2; exit 1;
    }
fi
[[ -f KernelSU/kernel/Kbuild && -f KernelSU/kernel/Kconfig ]] || { echo 'Unexpected SukiSU driver layout' >&2; exit 1; }
[[ -d drivers/kernelsu ]] || { echo 'drivers/kernelsu symlink is broken' >&2; exit 1; }
# The driver requires kprobes and does not implement the old inline-hook API.
# Disable SUSFS only for this disposable compile probe, never a release.
sed -i -E '/^CONFIG_KSU_SUSFS(=|_)/d; /^# CONFIG_KPROBES is not set$/d; /^CONFIG_KPROBES=/d' "$config"
printf '\nCONFIG_KPROBES=y\n' >> "$config"
echo 'WARNING: compile diagnostic only; SUSFS is disabled and the output is not boot-tested.'
echo "SukiSU commit $(git -C KernelSU rev-parse HEAD)"
