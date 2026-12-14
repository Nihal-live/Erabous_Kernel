#!/bin/bash
function compile()
{
[ -f ~/.bashrc ] && source ~/.bashrc >/dev/null 2>&1
[ -f ~/.profile ] && source ~/.profile >/dev/null 2>&1
# Always build from the top of the tree, so "bash /path/to/build.sh" works from
# any cwd: kbuild needs cwd to be the source dir even when O=out is given.
cd "$(dirname "$(readlink -f "$0")")" || exit 1
export LC_ALL=C
TANGGAL=$(date +"%Y%m%d-%H")
export ARCH=arm64
export KBUILD_BUILD_HOST=android-build
export KBUILD_BUILD_USER="bagaasadit"

# ---------------------------------------------------------------------------
# Host prerequisites. Check them here, before anything is downloaded, so a
# missing tool says so instead of surfacing as "failed to extract Neutron" or
# a kernel error 20 minutes in.
# ---------------------------------------------------------------------------
APT_DEPS="clang lld llvm zip ccache pigz zstd bc bison flex libssl-dev libelf-dev lz4 lzop"
missing=""
for tool in make tar zip nproc; do
    command -v "$tool" >/dev/null 2>&1 || missing="$missing $tool"
done
# one of curl/wget is enough to fetch the toolchain
command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1 || missing="$missing curl"
# kconfig needs these; kbuild only complains once it is already configuring
for tool in bc bison flex; do
    command -v "$tool" >/dev/null 2>&1 || missing="$missing $tool"
done
if [ -n "$missing" ]; then
    echo "ERROR: missing host tools:$missing" >&2
    echo "Install them (Debian/Ubuntu):" >&2
    echo "  sudo apt-get install -y --no-install-recommends $APT_DEPS" >&2
    exit 1
fi
# zstd is only needed to unpack the Neutron tarball; without it the script
# would silently fall back to system clang and then die on -mllvm -polly.
if ! command -v zstd >/dev/null 2>&1 && ! command -v unzstd >/dev/null 2>&1; then
    echo "WARNING: no zstd/unzstd - cannot unpack the Neutron .tar.zst, will try system LLVM"
fi

# Same flag set kbuild passes when CONFIG_LLVM_POLLY=y (see the Makefile).
# An LLVM without Polly accepts -mllvm -polly (it is only an unknown *pass*
# name, which LLVM tolerates) but rejects the individual -polly-* options, so
# the probe must use the full list to be meaningful.
POLLY_FLAGS="-mllvm -polly -mllvm -polly-run-inliner \
 -mllvm -polly-ast-use-context -mllvm -polly-detect-keep-going \
 -mllvm -polly-invariant-load-hoisting -mllvm -polly-vectorizer=stripmine \
 -mllvm -polly-loopfusion-greedy=1 -mllvm -polly-reschedule=1 \
 -mllvm -polly-postopts=1 -mllvm -polly-num-threads=0 \
 -mllvm -polly-omp-backend=LLVM -mllvm -polly-scheduling=dynamic \
 -mllvm -polly-scheduling-chunksize=1 -mllvm -polly-run-dce"

polly_probe()
{
    probe_dir=$(mktemp -d 2>/dev/null) || probe_dir=/tmp
    printf 'int probe(int a, int b) { return a * b + 1; }\n' > "${probe_dir}/polly-probe.c"
    # shellcheck disable=SC2086
    if "$1" -target aarch64-linux-gnu -O2 $POLLY_FLAGS \
         -c "${probe_dir}/polly-probe.c" -o "${probe_dir}/polly-probe.o" \
         >"${probe_dir}/polly-probe.log" 2>&1; then
        rm -rf "$probe_dir"
        return 0
    fi
    echo "ERROR: $1 does not accept the Polly flags that CONFIG_LLVM_POLLY=y requires:" >&2
    sed -n '1,15p' "${probe_dir}/polly-probe.log" >&2
    echo "Fix: use a Polly-enabled Neutron build, or set" >&2
    echo "  CONFIG_LLVM_POLLY=n  in arch/arm64/configs/vendor/xiaomi/miatoll_defconfig" >&2
    rm -rf "$probe_dir"
    return 1
}

# LLVM-only toolchain: NO GNU GCC / binutils anywhere in the target
# toolchain. Every binutils role (ar/nm/objcopy/objdump/readelf/strip/
# size/ld) is served by its llvm-* twin; assembly goes through clang's
# integrated assembler (LLVM_IAS=1). This tree has no 32-bit compat
# vDSO (vdso32 removed), so no arm32 GCC cross is needed either.
# CROSS_COMPILE is kept ONLY so kbuild derives the clang --target
# triple; no $(CROSS_COMPILE)* binary is ever invoked.
#
# Primary: Neutron Clang — LLVM built with PGO + BOLT + LTO + O3 and
# Polly bundled, specifically tuned for kernel compilation (the
# compiler binary itself is profile-optimized, so it also compiles
# faster than a generic distro clang). Pinned release tag for
# reproducible builds; override with NEUTRON_TAG / NEUTRON_DIR env.
# Fallback: system LLVM (apt / apt.llvm.org) if the download or the
# toolchain sanity check fails, so a Neutron outage can never break CI.
NEUTRON_TAG="${NEUTRON_TAG:-06092026}"
NEUTRON_DIR="${NEUTRON_DIR:-$HOME/neutron-clang}"
TOOLCHAIN_BIN=""
if [ -x "${NEUTRON_DIR}/bin/clang" ]; then
    TOOLCHAIN_BIN="${NEUTRON_DIR}/bin"
else
    rm -rf "${NEUTRON_DIR}"; mkdir -p "${NEUTRON_DIR}"
    NEUTRON_URL="https://github.com/Neutron-Toolchains/clang-build-catalogue/releases/download/${NEUTRON_TAG}/neutron-clang-${NEUTRON_TAG}.tar.zst"
    NEUTRON_TAR="/tmp/neutron-clang-${NEUTRON_TAG}.tar.zst"
    echo "Downloading Neutron Clang ${NEUTRON_TAG} ..."
    if { command -v curl >/dev/null 2>&1 && curl -fL --retry 3 --connect-timeout 20 -o "${NEUTRON_TAR}" "${NEUTRON_URL}"; } \
       || wget -q --tries=3 -O "${NEUTRON_TAR}" "${NEUTRON_URL}"; then
        if tar --use-compress-program=unzstd -xf "${NEUTRON_TAR}" -C "${NEUTRON_DIR}" 2>/dev/null \
           || tar -I zstd -xf "${NEUTRON_TAR}" -C "${NEUTRON_DIR}"; then
            rm -f "${NEUTRON_TAR}"
            if [ -x "${NEUTRON_DIR}/bin/clang" ]; then
                TOOLCHAIN_BIN="${NEUTRON_DIR}/bin"
            else
                # tarball may nest everything under a top-level dir
                NEUTRON_CC=$(find "${NEUTRON_DIR}" -maxdepth 4 -type f -name clang -path '*/bin/*' 2>/dev/null | head -1)
                [ -n "${NEUTRON_CC}" ] && TOOLCHAIN_BIN=$(dirname "${NEUTRON_CC}")
            fi
        else
            echo "WARNING: failed to extract Neutron tarball"
        fi
    else
        echo "WARNING: failed to download Neutron Clang"
    fi
fi
if [ -n "${TOOLCHAIN_BIN}" ] && [ -x "${TOOLCHAIN_BIN}/clang" ] && [ -x "${TOOLCHAIN_BIN}/ld.lld" ] && [ -x "${TOOLCHAIN_BIN}/llvm-ar" ]; then
    echo "Using Neutron Clang toolchain: ${TOOLCHAIN_BIN}"
elif [ -x /usr/bin/clang ] && [ -x /usr/bin/ld.lld ]; then
    TOOLCHAIN_BIN=/usr/bin
    echo "Neutron unavailable - falling back to system LLVM: ${TOOLCHAIN_BIN}"
else
    echo "ERROR: no usable LLVM toolchain found" >&2
    exit 1
fi
"${TOOLCHAIN_BIN}/clang" --version | head -2

# Fail here rather than 20 minutes into the build, on whichever toolchain the
# selection above actually picked.
polly_probe "${TOOLCHAIN_BIN}/clang" || exit 1

# ccache compiler cache (no-op when ccache is not installed)
CCACHE_BIN=""
if command -v ccache >/dev/null 2>&1; then
CCACHE_BIN="ccache "
export CCACHE_DIR="${CCACHE_DIR:-$HOME/.ccache}"
ccache -M "${CCACHE_MAXSIZE:-8G}" >/dev/null 2>&1
# Hash the compiler binary instead of stat'ing it. The toolchain arrives as
# an extracted tarball (or an Actions cache restore of one), so its mtime is
# not stable across runs - with the default mtime check that alone throws
# the whole restored cache away and every build starts cold.
export CCACHE_COMPILERCHECK=content
# The kernel embeds __DATE__/__TIME__ and build paths; letting those
# invalidate entries defeats the cache for no gain in correctness here.
export CCACHE_SLOPPINESS="time_macros,include_file_mtime,include_file_ctime,modules_install"
# Do not fold the build directory into the hash: the checkout path differs
# between the runner and a local build.
export CCACHE_NOHASHDIR=1
export CCACHE_BASEDIR="$(pwd)"
echo "ccache enabled: $(ccache --version 2>/dev/null | head -1)"
fi

rm -rf AnyKernel

# ---------------------------------------------------------------------------
# SukiSU-Nova driver. drivers/kernelsu is a symlink to ../KernelSU/kernel, so
# the driver source is not vendored in this tree. scripts/ksu-nova-erabous-setup.sh
# fetches it at a pinned commit, applies the 4.14 driver ports and adapts the
# tree's existing SUSFS hooks to it. It is idempotent, so running it here after
# CI already ran it only re-verifies.
# ---------------------------------------------------------------------------
case "${KSU_SETUP_SCRIPT:-scripts/ksu-nova-erabous-setup.sh}" in
    scripts/ksu-nova-erabous-setup.sh|scripts/ksu-main-diagnostic.sh) ;;
    *) echo "ERROR: invalid KSU_SETUP_SCRIPT" >&2; exit 1 ;;
esac
bash "${KSU_SETUP_SCRIPT:-scripts/ksu-nova-erabous-setup.sh}" || { echo " Failed to set up SukiSU"; exit 1; }
if [ ! -e drivers/kernelsu/Makefile ]; then
    echo "ERROR: drivers/kernelsu is not a usable symlink to ../KernelSU/kernel." >&2
    echo "       Check this tree out on a filesystem with symlink support." >&2
    exit 1
fi
echo "SukiSU-Nova: $(git -C KernelSU log -1 --format='%h %s')"


# ---------------------------------------------------------------------------
# DIAGNOSTIC 1: how the patched tree wires KernelSU <-> SUSFS <-> manager.
# Read-only, never fails the build. Output: ksu_diag.txt (also in the log).
# -R follows the drivers/kernelsu symlink; -r would silently skip it.
# ---------------------------------------------------------------------------
{
echo "##### extension / handler registration #####"
grep -RnE "ksu_register_extension|KSU_EXTENSION|registered handler|handler for susfs" \
    --include=*.c --include=*.h --include=Kconfig --include=Makefile --include=Kbuild \
    drivers/kernelsu KernelSU fs include 2>/dev/null | head -60
echo "##### susfs uname spoof #####"
grep -RnE "SPOOF_UNAME|set_uname|susfs_set_uname" \
    --include=*.c --include=*.h --include=Kconfig \
    drivers/kernelsu KernelSU fs include 2>/dev/null | head -30
echo "##### susfs handler id / caps / api #####"
grep -RnE "SUSFS_EXT|EXT_ID|ext_id|min_api|caps *=" \
    --include=*.c --include=*.h drivers/kernelsu KernelSU fs/susfs.c include/linux/susfs*.h 2>/dev/null | head -40
echo "##### manager signature table #####"
grep -RnE "apk_sign_keys|KSU_VERSION|KERNEL_SU_VERSION" \
    --include=*.c --include=*.h --include=Makefile --include=Kbuild \
    drivers/kernelsu KernelSU 2>/dev/null | head -30
echo "##### KSU/SUSFS in defconfig #####"
grep -nE "KSU|SUSFS" arch/arm64/configs/vendor/xiaomi/miatoll_defconfig | head -60
} 2>&1 | tee ksu_diag.txt || true
echo "===== END DIAGNOSTIC 1 ====="

make O=out ARCH=arm64 vendor/xiaomi/miatoll_defconfig || { echo " Failed to generate .config"; exit 1; }

# DIAGNOSTIC 2: what the final resolved .config actually contains.
{
echo "##### resolved out/.config KSU/SUSFS #####"
grep -nE "KSU|SUSFS" out/.config | head -80
} 2>&1 | tee -a ksu_diag.txt || true
echo "===== END DIAGNOSTIC 2 ====="
make O=out ARCH=arm64 headers_install INSTALL_HDR_PATH="$(pwd)/out/usr" || { echo " Failed to install headers"; exit 1; }
# SukiSU-Nova's preinit "runner" (nolibc) is built via a rule that may expect
# UAPI headers relative to the source tree rather than out/ (O=out). Mirror
# them into the source tree too as a harmless fallback.
make ARCH=arm64 headers_install INSTALL_HDR_PATH="$(pwd)/usr" || { echo " Failed to install in-tree headers"; exit 1; }
# keep the caller PATH: only the toolchain dir needs to win, and hardcoding
# /usr/bin:/bin ahead of $PATH silently hid a caller-supplied tool dir
# (found during a stubbed dry run of this script)
export PATH="${TOOLCHAIN_BIN}:$PATH"
# multithreaded gzip for Image.gz when pigz is available
KGZIP_BIN=gzip
command -v pigz >/dev/null 2>&1 && KGZIP_BIN=pigz
# A diagnostic compiles only the driver and continues after individual source
# errors to collect more compatibility failures. It cannot generate an Image.
MAKE_GOAL=""
MAKE_KEEP_GOING=""
if [ "${KSU_SETUP_SCRIPT:-}" = scripts/ksu-main-diagnostic.sh ]; then
    MAKE_GOAL="drivers/kernelsu/"
    MAKE_KEEP_GOING="-k"
    # The full kernel build normally generates these SELinux headers before
    # drivers use them; a driver-only goal must generate them explicitly.
    mkdir -p out/security/selinux out/ksu-diagnostic
    ${HOSTCC:-cc} -Iinclude/uapi -Iinclude -Isecurity/selinux/include \
        scripts/selinux/genheaders/genheaders.c -o out/ksu-diagnostic/genheaders || {
        echo "error: failed to compile the SELinux header generator" >&2; exit 1;
    }
    out/ksu-diagnostic/genheaders out/security/selinux/flask.h out/security/selinux/av_permissions.h || {
        echo "error: failed to generate SELinux headers" >&2; exit 1;
    }
fi
# slight overcommit: clang jobs stall on I/O; +2 keeps the vCPUs saturated
make ${MAKE_KEEP_GOING} -j$(( $(nproc --all) + 2 )) O=out \
                      KGZIP=${KGZIP_BIN} \
                      ARCH=arm64 \
                      LLVM=1 \
                      LLVM_IAS=1 \
                      CC="${CCACHE_BIN}${TOOLCHAIN_BIN}/clang" \
                      HOSTCC="${CCACHE_BIN}${TOOLCHAIN_BIN}/clang" \
                      HOSTCXX="${TOOLCHAIN_BIN}/clang++" \
                      CLANG_TRIPLE=aarch64-linux-gnu- \
                      CROSS_COMPILE=aarch64-linux-gnu- \
                      LD="${TOOLCHAIN_BIN}/ld.lld" \
                      AR="${TOOLCHAIN_BIN}/llvm-ar" \
                      NM="${TOOLCHAIN_BIN}/llvm-nm" \
                      OBJCOPY="${TOOLCHAIN_BIN}/llvm-objcopy" \
                      OBJDUMP="${TOOLCHAIN_BIN}/llvm-objdump" \
                      READELF="${TOOLCHAIN_BIN}/llvm-readelf" \
                      STRIP="${TOOLCHAIN_BIN}/llvm-strip" \
                      OBJSIZE="${TOOLCHAIN_BIN}/llvm-size" \
                      CONFIG_NO_ERROR_ON_MISMATCH=y ${MAKE_GOAL}
rc=$?
if command -v ccache >/dev/null 2>&1; then ccache -s 2>/dev/null | head -15; fi
if [ $rc -ne 0 ]; then
echo " Kernel build failed (make exit code $rc)"
exit $rc
fi
if [ -n "$MAKE_GOAL" ]; then
    echo "Diagnostic compilation finished; refusing to package a nonfunctional build." >&2
    exit 1
fi
}
# ---------------------------------------------------------------------------
# KPM: the kernel side (KSU bridge + arch/arm64/kernel/kp_syswrap.c stubs) is
# built by the kernel itself, but SukiSU's KPM also needs the KernelPatch
# payload injected into the *built* Image. Without this step the manager
# greys KPM out ("has_wrapper: 0" / -95) no matter how the config looks.
#   KPM_PATCH=0           skip the injection (KPM will be unavailable)
#   KPM_PATCH_BIN=<path>  use a local patch_linux binary instead of downloading
#   KPM_PATCH_URL=<url>   try this URL first
# ---------------------------------------------------------------------------
function kpm_inject()
{
if ! grep -qx 'CONFIG_KPM=y' out/.config 2>/dev/null; then
echo "KPM: CONFIG_KPM is off, nothing to inject"
return 0
fi

# 1) LTO is free to drop functions nothing calls. The stubs must survive into
#    kallsyms/System.map or KernelPatch cannot detect the syscall wrappers.
for sym in __arm64_sys_truncate __arm64_sys_openat; do
if ! grep -qw "$sym" out/System.map 2>/dev/null; then
echo "ERROR: $sym is missing from out/System.map (arch/arm64/kernel/kp_syswrap.c was dropped); KPM would be dead" >&2
exit 1
fi
done
echo "KPM: wrapper stubs present in System.map"

if [ "${KPM_PATCH:-1}" = "0" ]; then
echo "WARNING: KPM_PATCH=0 - shipping an Image WITHOUT the KernelPatch payload; KPM will show unavailable"
return 0
fi

# 2) inject the KernelPatch payload into the Image
boot=out/arch/arm64/boot
work=$(mktemp -d)
bin="${KPM_PATCH_BIN:-}"
if [ -z "$bin" ]; then
bin="$work/patch_linux"
got=0
for url in "${KPM_PATCH_URL:-}" \
"https://raw.githubusercontent.com/ShirkNeko/SukiSU_patch/refs/heads/main/kpm/patch_linux" \
"https://raw.githubusercontent.com/SukiSU-Ultra/SukiSU_patch/refs/heads/main/kpm/patch_linux"; do
[ -n "$url" ] || continue
echo "KPM: fetching $url"
if { command -v curl >/dev/null 2>&1 && curl -fL --retry 3 --connect-timeout 20 -o "$bin" "$url"; } \
|| wget -q --tries=3 -O "$bin" "$url"; then
if head -c 4 "$bin" | grep -q ELF; then got=1; break; fi
echo "KPM: $url did not return a binary, trying the next one"
fi
done
if [ "$got" != "1" ]; then
echo "ERROR: could not download the KPM patch tool. Set KPM_PATCH_URL / KPM_PATCH_BIN, or KPM_PATCH=0 to build without KPM." >&2
exit 1
fi
fi
chmod +x "$bin"

cp "$boot/Image" "$work/Image"

# If CONFIG_FAKE_UNAME_5_15=y is active, patch_linux misreads linux_banner as
# GKI 5.15 and injects broken GKI hooks. Temporarily swap the 8-byte version
# string to real 4.14.357 in-place so patch_linux uses Non-GKI 4.14 logic,
# then restore 5.15.207 in oImage afterwards.
python3 - "$work/Image" << 'PY'
import sys
p = sys.argv[1]
data = open(p, "rb").read()
if b"Linux version 5.15.207" in data:
    open(p, "wb").write(data.replace(b"Linux version 5.15.207", b"Linux version 4.14.357", 1))
    print("KPM: temporarily masked fake 5.15.207 banner -> 4.14.357 for Non-GKI detection")
PY

( cd "$work" && "$bin" ) || { echo "ERROR: KPM patch tool failed" >&2; exit 1; }
if [ ! -s "$work/oImage" ]; then
echo "ERROR: KPM patch tool produced no oImage" >&2
exit 1
fi

python3 - "$work/oImage" << 'PY'
import sys
p = sys.argv[1]
data = open(p, "rb").read()
if b"Linux version 4.14.357" in data:
    open(p, "wb").write(data.replace(b"Linux version 4.14.357", b"Linux version 5.15.207", 1))
    print("KPM: restored fake 5.15.207 banner in patched oImage")
PY

if [ "$(stat -c%s "$work/oImage")" -le "$(stat -c%s "$boot/Image")" ] || cmp -s "$work/oImage" "$boot/Image"; then
echo "ERROR: patched Image is not larger than the original - nothing was injected" >&2
exit 1
fi
cp "$boot/Image" "$boot/Image.unpatched"
cp "$work/oImage" "$boot/Image"
rm -rf "$work"
echo "KPM: KernelPatch payload injected ($(stat -c%s "$boot/Image.unpatched") -> $(stat -c%s "$boot/Image") bytes)"
}
function zupload()
{
kimage=out/arch/arm64/boot/Image
if [ ! -f "$kimage" ]; then
echo " Failed To Compile Kernel (missing $kimage)"
exit 1
fi
if [ ! -f out/arch/arm64/boot/dtbo.img ]; then
echo " Failed To Compile dtbo.img"
exit 1
fi
if [ -f out/arch/arm64/boot/dts/qcom/cust-atoll-ab.dtb ]; then
dtb_src=out/arch/arm64/boot/dts/qcom/cust-atoll-ab.dtb
elif [ -f out/arch/arm64/boot/dtb.img ]; then
dtb_src=out/arch/arm64/boot/dtb.img
else
echo " Failed To Compile DTB (missing cust-atoll-ab.dtb / dtb.img)"
exit 1
fi

echo -e " Kernel Compile Successful"
ERABOUS_VER=$(sed -n 's/^CONFIG_LOCALVERSION="-Erabous-\([^"]*\)"/\1/p' arch/arm64/configs/vendor/xiaomi/miatoll_defconfig)
[ -n "$ERABOUS_VER" ] || ERABOUS_VER="v1.0.0"
rm -rf AnyKernel
cp -a AnyKernel3 AnyKernel
cp "$kimage" AnyKernel/Image
cp "$dtb_src" AnyKernel/dtb
cp out/arch/arm64/boot/dtbo.img AnyKernel/dtbo.img
cd AnyKernel
zip -r9 "Erabous-Kernel-${ERABOUS_VER}-Nova-miatoll-${TANGGAL}.zip" *
cd ../
}
compile
kpm_inject
zupload
