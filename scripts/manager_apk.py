#!/usr/bin/env python3
"""Validate manager APK identity and add explicitly selected signer keys.

The current builtin driver accepts only a single APK v2 signature block plus
optional verity padding; a v1/v3-only APK is not usable by this driver. The
APK signature is verified with Android's apksigner, not merely parsed.
"""
import argparse
import hashlib
import json
import re
import struct
import subprocess
import sys
from pathlib import Path
from urllib.parse import urlparse

V2 = 0x7109871A
VERITY = 0x42726577
MAX_APK = 256 * 1024 * 1024


def take(data, offset, size):
    if offset < 0 or size < 0 or offset + size > len(data):
        raise ValueError('truncated APK signing block')
    return data[offset:offset + size]


def lp(data, offset=0):
    size = struct.unpack('<I', take(data, offset, 4))[0]
    return take(data, offset + 4, size), offset + 4 + size


def v2_certificate(path):
    path = Path(path)
    if not 0 < path.stat().st_size <= MAX_APK:
        raise ValueError('APK size outside allowed range')
    data = path.read_bytes()
    eocd = data.rfind(b'PK\x05\x06', max(0, len(data) - 65557))
    if eocd < 0 or len(data) - eocd < 22:
        raise ValueError('ZIP end record not found')
    comment = struct.unpack('<H', take(data, eocd + 20, 2))[0]
    if eocd + 22 + comment != len(data):
        raise ValueError('invalid ZIP end record')
    cd_size, cd = struct.unpack('<II', take(data, eocd + 12, 8))
    if cd + cd_size != eocd or cd < 32 or take(data, cd - 16, 16) != b'APK Sig Block 42':
        raise ValueError('APK v2 signing block is missing or malformed')
    size = struct.unpack('<Q', take(data, cd - 24, 8))[0]
    start = cd - size - 8
    if size < 24 or start < 0 or struct.unpack('<Q', take(data, start, 8))[0] != size:
        raise ValueError('invalid APK signing block size')
    pos, end, v2 = start + 8, cd - 24, []
    while pos < end:
        length = struct.unpack('<Q', take(data, pos, 8))[0]
        pos += 8
        if length < 4 or pos + length > end:
            raise ValueError('invalid APK signing pair')
        ident = struct.unpack('<I', take(data, pos, 4))[0]
        value = take(data, pos + 4, length - 4)
        if ident == V2:
            v2.append(value)
        elif ident != VERITY:
            raise ValueError(f'driver rejects APK signing block id 0x{ident:08x}; use a v2-only APK')
        pos += length
    if pos != end or len(v2) != 1:
        raise ValueError('expected exactly one APK v2 signing block')
    signers, _ = lp(v2[0])
    signer, next_signer = lp(signers)
    if next_signer != len(signers):
        raise ValueError('multiple v2 signers are not supported')
    signed, _ = lp(signer)
    _, off = lp(signed)  # digests
    certs, _ = lp(signed, off)
    cert, _ = lp(certs)
    if not 0 < len(cert) <= 4096:
        raise ValueError('invalid signing certificate size')
    return len(cert), hashlib.sha256(cert).hexdigest()


def run(*args):
    p = subprocess.run(args, text=True, capture_output=True)
    if p.returncode:
        raise ValueError(f'{args[0]} failed: {(p.stderr or p.stdout).strip()}')
    return p.stdout


def verify_apk(path, package=None):
    size, digest = v2_certificate(path)
    badging = run('aapt', 'dump', 'badging', str(path))
    match = re.search(r"^package: name='([^']+)'", badging, re.M)
    if not match or not re.fullmatch(r'[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+', match.group(1)):
        raise ValueError('invalid APK package name')
    apk_package = match.group(1)
    if len(apk_package) >= 128:
        raise ValueError('APK package name too long')
    if package is not None and apk_package != package:
        raise ValueError(f'APK package must be {package}; got {apk_package}')
    result = run('apksigner', 'verify', '--verbose', '--print-certs', '--min-sdk-version', '24', str(path))
    if not re.search(r'Verified using v2 scheme[^:]*:\s*true', result, re.I):
        raise ValueError('apksigner did not verify a v2 signature')
    if not re.search(r'Number of signers:\s*1\b', result):
        raise ValueError('APK must have exactly one verified signer')
    m = re.search(r'Signer #1 certificate SHA-256 digest:\s*([0-9a-fA-F:]+)', result)
    if not m or m.group(1).replace(':', '').lower() != digest:
        raise ValueError('verified signing certificate does not match APK v2 certificate')
    return apk_package, size, digest


def expected_package(root):
    mk = Path(root) / 'kernel/kbuild-config/manager.mk'
    if mk.exists():
        m = re.search(r'^KSU_PACKAGE_NAME\s*:?=\s*([\w.]+)\s*$', mk.read_text(), re.M)
        if m:
            return m.group(1)
    raise ValueError('cannot determine manager package from the selected driver; refusing to guess')


def pin_source(path, pairs):
    p = Path(path)
    s = p.read_text()
    # The older builtin uses a key table; the newer one uses signature checks.
    table = 'apk_sign_keys[] = {'
    marker = 'bool is_manager_apk(char *path)\n{'
    additions = []
    for size, digest in pairs:
        if not 0 < size <= 4096 or not re.fullmatch(r'[0-9a-f]{64}', digest):
            raise ValueError('invalid certificate identity')
        tag = 'ERABOUS_MANAGER_SIGNATURE_' + digest
        if tag in s:
            continue
        if table in s:
            additions.append(f'\n    {{ 0x{size:x}, "{digest}" }}, // {tag}')
        elif marker in s:
            additions.append(f'\n\t/* {tag} */\n\tif (check_v2_signature(path, 0x{size:x}, "{digest}"))\n\t\treturn true;')
        else:
            raise ValueError('unsupported driver signer layout; refusing to patch')
    anchor = table if table in s else marker
    if additions:
        s = s.replace(anchor, anchor + ''.join(additions), 1)
        p.write_text(s)


def verify_pin(path, pairs):
    s = Path(path).read_text()
    for size, digest in pairs:
        tag = 'ERABOUS_MANAGER_SIGNATURE_' + digest
        if tag not in s or not re.search(rf'(?:0x0*{size:x}|{size})\s*,\s*"{digest}"', s, re.I):
            raise ValueError(f'signer {digest} is not pinned in driver source')


def verify_upstream(root, pair):
    size, digest = pair
    root = Path(root) / 'kernel'
    source = (root / 'manager/apk_sign.c').read_text()
    # Check the driver's built-in literal checks or its EXPECTED_* make values.
    if re.search(rf'check_v2_signature\(path,\s*(?:0x0*{size:x}|{size}),\s*"{digest}"\)', source, re.I):
        return
    mk = root / 'kbuild-config/manager.mk'
    if mk.exists():
        s = mk.read_text()
        sm = re.search(r'^KSU_EXPECTED_SIZE\s*:?=\s*(\S+)', s, re.M)
        hm = re.search(r'^KSU_EXPECTED_HASH\s*:?=\s*([0-9a-f]{64})', s, re.M)
        if sm and hm and int(sm.group(1), 0) == size and hm.group(1) == digest:
            return
    if re.search(rf'\{{\s*(?:0x0*{size:x}|{size})\s*,\s*"{digest}"\s*\}}', source, re.I):
        return
    raise ValueError('official APK signer is not in the selected driver trusted keys')


def pick_release(path):
    release = json.loads(Path(path).read_text())
    assets = [a for a in release.get('assets', []) if re.fullmatch(r'SukiSU_Nova_.*-arm64-v8a-release\.apk', a.get('name', ''))]
    if release.get('draft') or len(assets) != 1:
        raise ValueError('official release does not have exactly one arm64 release APK')
    url = assets[0].get('browser_download_url', '')
    u = urlparse(url)
    if u.scheme != 'https' or u.netloc != 'codeberg.org' or not u.path.startswith('/zako_nya/SukiSU/releases/download/'):
        raise ValueError('unexpected official manager APK URL')
    return url


def main():
    parser = argparse.ArgumentParser()
    subs = parser.add_subparsers(dest='cmd', required=True)
    verify = subs.add_parser('verify-apk'); verify.add_argument('apk'); verify.add_argument('driver'); verify.add_argument('--custom', action='store_true')
    package = subs.add_parser('expected-package'); package.add_argument('driver')
    for name in ('pin', 'verify-pin'):
        p = subs.add_parser(name); p.add_argument('source'); p.add_argument('pairs', nargs='+')
    trusted = subs.add_parser('verify-upstream'); trusted.add_argument('driver'); trusted.add_argument('pair')
    pick = subs.add_parser('pick-release'); pick.add_argument('json')
    a = parser.parse_args()
    if a.cmd == 'verify-apk':
        package, size, digest = verify_apk(a.apk, None if a.custom else expected_package(a.driver))
        print(f'{package}:{size}:{digest}' if a.custom else f'{size}:{digest}')
    elif a.cmd == 'expected-package':
        print(expected_package(a.driver))
    elif a.cmd in ('pin', 'verify-pin'):
        pairs = [(int(x.split(':')[0]), x.split(':')[1]) for x in a.pairs]
        (pin_source if a.cmd == 'pin' else verify_pin)(a.source, pairs)
    elif a.cmd == 'verify-upstream':
        size, digest = a.pair.split(':'); verify_upstream(a.driver, (int(size), digest))
    else:
        print(pick_release(a.json))


if __name__ == '__main__':
    try:
        main()
    except (ValueError, OSError, struct.error, IndexError) as exc:
        print(f'manager APK error: {exc}', file=sys.stderr)
        sys.exit(1)
