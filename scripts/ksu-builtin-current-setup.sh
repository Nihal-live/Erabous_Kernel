#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Integration for the current SukiSU builtin unity driver and Erabous 4.14.
# Called only after ksu-nova-erabous-setup.sh has fetched the selected ref.
set -euo pipefail
cd "$(dirname "$0")/.."
KSU_DIR="${KSU_DIR:-KernelSU}"
DEFCONFIG="${DEFCONFIG:-arch/arm64/configs/vendor/xiaomi/miatoll_defconfig}"
MODE=apply
[[ "${1:-}" != --check ]] || MODE=check
log() { printf '[ksu-builtin] %s\n' "$*"; }
ok() { log "ok: $*"; }
warn() { log "warning: $*" >&2; }
die() { log "ERROR: $*" >&2; exit 1; }
[[ -f "$KSU_DIR/kernel/core/unity.h" ]] || die "unsupported driver layout"
grep -qE '^[[:space:]]*config[[:space:]]+KSU_SUSFS([[:space:]]|$)' "$KSU_DIR/kernel/Kconfig" || die "builtin SUSFS configuration is missing"
if grep -q '^CONFIG_KPM=y' "$DEFCONFIG"; then
    die "KPM on the current builtin driver has not been validated for Erabous 4.14; use kpm=off"
fi
if [[ ! -e drivers/kernelsu ]]; then
    if [[ "$MODE" == check ]]; then die "drivers/kernelsu symlink missing"; fi
    log "creating drivers/kernelsu -> ../$KSU_DIR/kernel"
    ln -sfn "../$KSU_DIR/kernel" drivers/kernelsu
fi
[[ -d drivers/kernelsu ]] || die "drivers/kernelsu does not point at $KSU_DIR/kernel"

if [[ "$MODE" != check ]]; then
    # setup.sh only greps for the word "kernelsu", so a vendor tree that
    # carries a stale `obj-$(CONFIG_WITH_KERNEL_SU) += kernelsu/` line makes it
    # report success without ever adding the CONFIG_KSU rule. The build then
    # fails at the final link with every ksu_handle_* symbol undefined.
    if ! grep -qE '^[[:space:]]*obj-\$\(CONFIG_KSU\)[[:space:]]*\+=[[:space:]]*kernelsu/?[[:space:]]*$' drivers/Makefile; then
        if grep -qE '^[[:space:]]*obj-\$\(CONFIG_[A-Z0-9_]+\)[[:space:]]*\+=[[:space:]]*kernelsu/?[[:space:]]*$' drivers/Makefile; then
            sed -i -E 's@^[[:space:]]*obj-\$\(CONFIG_[A-Z0-9_]+\)[[:space:]]*\+=[[:space:]]*kernelsu/?[[:space:]]*$@obj-$(CONFIG_KSU) += kernelsu/@' drivers/Makefile
            warn "normalized stale drivers/Makefile guard to CONFIG_KSU"
        else
            log "wiring drivers/Makefile"
            printf '\nobj-$(CONFIG_KSU) += kernelsu/\n' >> drivers/Makefile
        fi
    fi
    if ! grep -qF 'drivers/kernelsu/Kconfig' drivers/Kconfig; then
        log "wiring drivers/Kconfig"
        # Appended, not inserted before the first `endmenu`: two `endmenu`
        # lines exist in some vendor trees and sed would split the menu.
        printf '\nsource "drivers/kernelsu/Kconfig"\n' >> drivers/Kconfig
    fi
fi
grep -qE '^[[:space:]]*obj-\$\(CONFIG_KSU\)[[:space:]]*\+=[[:space:]]*kernelsu/?[[:space:]]*$' drivers/Makefile \
    || die "drivers/Makefile is not wired for CONFIG_KSU"
grep -qF 'drivers/kernelsu/Kconfig' drivers/Kconfig \
    || die "drivers/Kconfig is not wired for config KSU"
ok "drivers/Makefile + drivers/Kconfig wired"


# Current builtin exports a static key, matching the existing Erabous hooks.
# Its read hook now takes just the fd; adapt both the declaration and call.
if [[ "$MODE" != check ]]; then
    python3 - fs/read_write.c <<'PYCODE'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text()
old = 'extern int ksu_handle_sys_read(unsigned int fd, char __user **buf_ptr,\n\t\t\t       size_t *count_ptr);'
new = 'extern void ksu_handle_sys_read(unsigned int fd);'
if old in s:
    s = s.replace(old, new, 1)
elif new not in s:
    raise SystemExit('unsupported SUSFS sys_read declaration')
s = s.replace('ksu_handle_sys_read(fd, &buf, &count);', 'ksu_handle_sys_read(fd);')
p.write_text(s)
PYCODE
    # The current driver also supports newer SUSFS revisions. Erabous v2.4
    # lacks the optional sus-path UID command, but has the priority filter.
    python3 - "$KSU_DIR" <<'PYCODE'
from pathlib import Path
import sys
root = Path(sys.argv[1]) / 'kernel'
p = root / 'supercall/supercall.c'
s = p.read_text()
old = ('\t\tcase CMD_SUSFS_SET_SUS_PATH_UID_FILTER:\n'
       '\t\t\tsusfs_set_sus_path_uid_filter(arg);\n'
       '\t\t\treturn 0;\n')
new = '#ifdef CMD_SUSFS_SET_SUS_PATH_UID_FILTER\n' + old + '#endif\n'
if new not in s:
    if old not in s:
        raise SystemExit('SUSFS UID filter command anchor changed')
    s = s.replace(old, new, 1)
    p.write_text(s)
p = root / 'manager/pkg_observer.c'
s = p.read_text()
old = ('#if defined(CONFIG_KSU_SUSFS_SUS_PATH) \n'
       '\t// Renew the sus path uid bitmap filter after packages.list changed\n'
       '\tsusfs_parse_sus_path_app_strings();\n'
       '#endif // CONFIG_KSU_SUSFS_SUS_PATH\n')
new = ('#ifdef CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER\n'
       '\tsusfs_parse_priority_app_strings();\n'
       '#endif\n'
       '#if defined(CONFIG_KSU_SUSFS_SUS_PATH) && defined(CMD_SUSFS_SET_SUS_PATH_UID_FILTER)\n'
       '\tsusfs_parse_sus_path_app_strings();\n'
       '#endif\n')
if old in s:
    s = s.replace(old, new, 1)
    p.write_text(s)
elif new not in s:
    raise SystemExit('SUSFS package observer anchor changed')
PYCODE
    python3 - security/selinux/hooks.c security/selinux/selinuxfs.c <<'PY'
import re
import sys

OPEN = re.compile(r'#\s*ifdef\s+CONFIG_KSU_SUSFS\s*(//.*|/\*.*)?$')
ANY_IF = re.compile(r'#\s*if(n?def)?\b')

def strip(src, path):
    out, stack, removed = [], [], 0
    for line in src.split("\n"):
        s = line.strip()
        dropping = any(f["ksu"] and f["drop"] for f in stack)
        if OPEN.match(s):
            stack.append({"ksu": True, "drop": True})
            removed += 1
            continue
        if ANY_IF.match(s):
            stack.append({"ksu": False, "drop": False})
        elif re.match(r'#\s*elif\b', s) and stack and stack[-1]["ksu"]:
            sys.exit("[ksu-nova] ERROR: " + path + ": #elif inside a CONFIG_KSU_SUSFS block")
        elif re.match(r'#\s*else\b', s) and stack and stack[-1]["ksu"]:
            stack[-1]["drop"] = False
            continue
        elif re.match(r'#\s*endif\b', s):
            if not stack:
                sys.exit("[ksu-nova] ERROR: " + path + ": unbalanced #endif")
            if stack.pop()["ksu"]:
                continue
        if not dropping:
            out.append(line)
    if stack:
        sys.exit("[ksu-nova] ERROR: " + path + ": unterminated #if")
    return "\n".join(out), removed

for path in sys.argv[1:]:
    src = open(path).read()
    new, removed = strip(src, path)
    if removed == 0:
        print("[ksu-nova]   " + path + ": SELinux-hide glue already removed")
        continue
    open(path, "w").write(new)
    print("[ksu-nova]   " + path + ": removed %d CONFIG_KSU_SUSFS block(s), stock code kept" % removed)
PY
fi
for sym in ksu_handle_execveat ksu_handle_execveat_sucompat \
           ksu_handle_post_execveat_sucompat ksu_handle_input_handle_event \
           ksu_handle_sys_reboot ksu_handle_setresuid ksu_handle_faccessat \
           ksu_handle_stat ksu_handle_vfs_fstat ksu_handle_sys_read \
           ksu_is_init_rc_hook_enabled ksu_is_input_hook_enabled \
           ksu_su_compat_enabled __ksu_is_allow_uid_for_current \
           susfs_ksu_sid susfs_priv_app_sid; do
    grep -rqw "$sym" "$KSU_DIR/kernel" || die "missing driver symbol: $sym"
done
grep -q '^CONFIG_KSU=y' "$DEFCONFIG" || die "CONFIG_KSU is not enabled"
grep -q '^CONFIG_KSU_SUSFS=y' "$DEFCONFIG" || die "CONFIG_KSU_SUSFS is not enabled"
grep -q 'extern void ksu_handle_sys_read(unsigned int fd);' fs/read_write.c || die "read hook signature not adapted"
ok "current builtin driver wired to Erabous inline SUSFS hooks (KPM disabled)"
