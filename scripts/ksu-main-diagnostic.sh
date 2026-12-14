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
# Temporary compile shims only: the 4.14 syscall ABI does not match the new
# driver's pt_regs ABI. These declarations must never be considered a port.
python3 - <<'PYCODE'
from pathlib import Path
p = Path('KernelSU/kernel/hook/syscall_hook.h')
s = p.read_text()
anchor = '#elif defined(__riscv)\ntypedef long (*syscall_fn_t)(const struct pt_regs *);'
if 'KSU_414_DIAGNOSTIC_SYSCALL_TYPE' not in s:
    if anchor not in s:
        raise SystemExit('syscall type anchor changed; refusing diagnostic shim')
    s = s.replace(anchor, '#elif defined(__aarch64__)\n/* KSU_414_DIAGNOSTIC_SYSCALL_TYPE: compile probe, NOT ABI compatible. */\ntypedef long (*syscall_fn_t)(const struct pt_regs *);\n' + anchor, 1)
    p.write_text(s)
p = Path('KernelSU/kernel/feature/sucompat.c')
s = p.read_text()
if '#include <linux/pgtable.h>' in s:
    s = s.replace('#include <linux/pgtable.h>', '#include <asm/pgtable.h> /* 4.14 compile probe */', 1)
    p.write_text(s)
p = Path('KernelSU/kernel/infra/seccomp_cache.c')
s = p.read_text()
if 'KSU_414_DIAGNOSTIC_NO_SECCOMP_CACHE' not in s:
    # Erabous 4.14's struct seccomp_filter has no action cache at all.
    s = ('/* KSU_414_DIAGNOSTIC_NO_SECCOMP_CACHE */\n'
         '#include "infra/seccomp_cache.h"\n'
         '#if LINUX_VERSION_CODE < KERNEL_VERSION(5, 9, 0)\n'
         'void ksu_seccomp_clear_cache(struct seccomp_filter *f, int nr) {}\n'
         'void ksu_seccomp_allow_cache(struct seccomp_filter *f, int nr) {}\n'
         '#else\n' + s + '\n#endif\n')
    s = '#include <linux/version.h>\n' + s
    p.write_text(s)
p = Path('KernelSU/kernel/hook/arm64/patch_memory.c')
s = p.read_text()
s = s.replace('__pte_to_phys(*pte)', '(pte_pfn(*pte) << PAGE_SHIFT)')
s = s.replace('__flush_icache_range(start, end)', 'flush_icache_range(start, end)')
s = s.replace('copy_to_kernel_nofault(map, src, len)', 'probe_kernel_write(map, src, len)')
p.write_text(s)
p = Path('KernelSU/kernel/manager/pkg_observer.c')
s = p.read_text()
anchor = 'static const struct fsnotify_ops ksu_ops = {\n    .handle_inode_event = ksu_handle_inode_event,'
wrapper = """/* KSU_414_DIAGNOSTIC_FSNOTIFY: adapt the legacy callback signature. */
static int ksu_414_handle_event(struct fsnotify_group *group, struct inode *inode,
    struct fsnotify_mark *inode_mark, struct fsnotify_mark *mount_mark, u32 mask,
    const void *data, int data_type, const unsigned char *name, u32 cookie,
    struct fsnotify_iter_info *iter_info)
{
    struct qstr q;
    if (!name) return 0;
    q.name = name;
    q.len = strlen(name);
    return ksu_handle_inode_event(inode_mark, mask, inode, NULL, &q, cookie);
}
static const struct fsnotify_ops ksu_ops = {
    .handle_event = ksu_414_handle_event,"""
if 'KSU_414_DIAGNOSTIC_FSNOTIFY' not in s:
    if anchor not in s:
        raise SystemExit('fsnotify callback anchor changed')
    s = s.replace(anchor, wrapper, 1)
    p.write_text(s)
p = Path('KernelSU/kernel/infra/file_wrapper.c')
s = p.read_text()
if 'KSU_414_DIAGNOSTIC_NO_IOPOLL' not in s:
    a = s.index('#if LINUX_VERSION_CODE >= KERNEL_VERSION(6, 1, 0)\nstatic int ksu_wrapper_iopoll')
    b = s.index('#if LINUX_VERSION_CODE < KERNEL_VERSION(6, 6, 0)\nstatic int ksu_wrapper_iterate', a)
    s = s[:a] + '/* KSU_414_DIAGNOSTIC_NO_IOPOLL */\n#if 0\n' + s[a:b] + '#endif\n' + s[b:]
    a = s.index('static loff_t ksu_wrapper_remap_file_range')
    b = s.index('static void ksu_release_file_wrapper', a)
    s = s[:a] + '#if 0 /* unavailable 4.14 file operations */\n' + s[a:b] + '#endif\n' + s[b:]
    for line in s.splitlines(keepends=True):
        if any(name in line for name in ('p->ops.iopoll =', 'p->ops.mmap_supported_flags =', 'p->ops.remap_file_range =', 'p->ops.fadvise =')):
            s = s.replace(line, '', 1)
    p.write_text(s)
p = Path('KernelSU/kernel/manager/pkg_observer.c')
s = p.read_text().replace('fsnotify_add_inode_mark(m, inode, 0)', 'fsnotify_add_mark(m, inode, NULL, 0)')
p.write_text(s)
p = Path('KernelSU/kernel/core/init.c')
s = p.read_text()
anchor = 'MODULE_LICENSE("GPL");'
if 'KSU_414_DIAGNOSTIC_IMPORT_NS' not in s:
    if anchor not in s:
        raise SystemExit('module metadata anchor changed; refusing diagnostic shim')
    s = s.replace(anchor, '/* KSU_414_DIAGNOSTIC_IMPORT_NS: old kernel has no namespaces. */\n#ifndef MODULE_IMPORT_NS\n#define MODULE_IMPORT_NS(ns)\n#endif\n' + anchor, 1)
    p.write_text(s)
PYCODE
# Reuse the original setup script's standard UAPI mount header.
if [[ ! -f include/uapi/linux/mount.h ]]; then
    awk '/cat > include\/uapi\/linux\/mount.h <<.EOF./ {copy=1;next} copy && /^EOF$/ {exit} copy {print}' scripts/ksu-nova-erabous-setup.sh > include/uapi/linux/mount.h
    grep -q _UAPI_LINUX_MOUNT_H include/uapi/linux/mount.h || { echo 'mount header extraction failed' >&2; exit 1; }
fi
# The driver requires kprobes and does not implement the old inline-hook API.
# Disable SUSFS only for this disposable compile probe, never a release.
sed -i -E '/^CONFIG_KSU_SUSFS(=|_)/d; /^# CONFIG_KPROBES is not set$/d; /^CONFIG_KPROBES=/d' "$config"
printf '\nCONFIG_KPROBES=y\n' >> "$config"
echo 'WARNING: compile diagnostic only; SUSFS is disabled and the output is not boot-tested.'
echo "SukiSU commit $(git -C KernelSU rev-parse HEAD)"
