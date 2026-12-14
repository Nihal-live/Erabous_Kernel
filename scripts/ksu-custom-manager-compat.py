#!/usr/bin/env python3
"""Patch the builtin driver for explicitly verified custom package/signers."""
import re
import sys
from pathlib import Path
from manager_apk import expected_package


def replace_once(s, old, new):
    if s.count(old) != 1:
        raise ValueError('unsupported manager tracker layout; refusing to patch')
    return s.replace(old, new, 1)


def main(root, pairs):
    default_package = expected_package(root)
    root = Path(root) / 'kernel/manager'
    apk, tracker = root / 'apk_sign.c', root / 'throne_tracker.c'
    dynamic = root.parent / 'extension/dynamic_manager.c'
    a, t, d = apk.read_text(), tracker.read_text(), dynamic.read_text()
    if 'ERABOUS_CUSTOM_PACKAGE' in a or 'ERABOUS_CUSTOM_TRACKER' in t:
        raise ValueError('manager compatibility patch already present')
    packages = {}
    for identity in dict.fromkeys(pairs):
        package, size, digest = identity.split(':')
        size = int(size)
        if (len(package) >= 128 or not re.fullmatch(r'[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+', package)
                or not 0 < size <= 4096 or not re.fullmatch('[0-9a-f]{64}', digest)):
            raise ValueError('invalid package or certificate identity')
        packages.setdefault(package, []).append(f'check_v2_signature(path, 0x{size:x}, "{digest}")')
    if not packages:
        raise ValueError('no verified custom certificates')
    # Match the candidate directory and bind each custom package to its own
    # selected certificates, rather than making those keys global signers.
    marker = 'bool is_manager_apk(char *path)\n{'
    inserted = '''bool is_manager_apk(char *path)
{
	/* ERABOUS_CUSTOM_PACKAGE: bind each package to its verified keys. */
	char erabous_dir[384], erabous_pkg[KSU_MAX_PACKAGE_NAME];
	char *erabous_slash;
	if (strscpy(erabous_dir, path, sizeof(erabous_dir)) < 0)
		return false;
	erabous_slash = strrchr(erabous_dir, '/');
	if (!erabous_slash)
		return false;
	*erabous_slash = '\\0';
	if (get_pkg_from_apk_dir_path(erabous_pkg, erabous_dir) < 0)
		return false;
''' + ''.join(('\n\tif (!strcmp(erabous_pkg, \"' + package + '\") && (' + ' || '.join(checks) + '))\n\t\treturn true;' if package == default_package else '\n\tif (!strcmp(erabous_pkg, \"' + package + '\"))\n\t\treturn ' + ' ||\n\t\t\t'.join(checks) + ';') for package, checks in packages.items()) + '''
'''
    a = replace_once(a, marker, inserted)
    old = '#define test_extra_pkgs(tgt) (is_kowsu_apk(tgt) || is_midorisu_apk(tgt))'
    extra = ''.join(' || extra_manager_apk(tgt, "' + package + '")' for package in packages)
    new = '#define test_extra_pkgs(tgt) (is_kowsu_apk(tgt) || is_midorisu_apk(tgt)' + extra + ') /* ERABOUS_CUSTOM_TRACKER */'
    t = replace_once(t, old, new)
    # Keep verified tree APK identities separate from Nova's mutable dynamic
    # list. Both lists are consulted by the normal manager authorization path.
    marker = 'bool ksu_manager_package_authorized(const char *package, uid_t uid)'
    extra_state = r"""/* ERABOUS_MULTI_MANAGER: only APKs verified during the latest scan. */
#define ERABOUS_MAX_MANAGERS 64
struct erabous_manager_identity {
    uid_t appid;
    char package[KSU_MAX_PACKAGE_NAME];
};
static DEFINE_RWLOCK(erabous_manager_lock);
static struct erabous_manager_identity erabous_managers[ERABOUS_MAX_MANAGERS];
static unsigned int erabous_manager_count;

static void erabous_managers_reset(void)
{
    write_lock(&erabous_manager_lock);
    erabous_manager_count = 0;
    memset(erabous_managers, 0, sizeof(erabous_managers));
    write_unlock(&erabous_manager_lock);
}

static void erabous_manager_add(const char *package, uid_t uid)
{
    unsigned int i;
    write_lock(&erabous_manager_lock);
    for (i = 0; i < erabous_manager_count; i++) {
        if (erabous_managers[i].appid == uid % KSU_PER_USER_RANGE &&
            !strcmp(erabous_managers[i].package, package))
            goto done;
    }
    if (erabous_manager_count < ERABOUS_MAX_MANAGERS) {
        erabous_managers[erabous_manager_count].appid = uid % KSU_PER_USER_RANGE;
        strscpy(erabous_managers[erabous_manager_count].package, package,
                sizeof(erabous_managers[0].package));
        erabous_manager_count++;
    } else {
        pr_warn("erabous: too many verified managers\n");
    }
done:
    write_unlock(&erabous_manager_lock);
}

static bool erabous_manager_authorized(const char *package, uid_t uid)
{
    unsigned int i;
    bool found = false;
    read_lock(&erabous_manager_lock);
    for (i = 0; i < erabous_manager_count; i++) {
        if (erabous_managers[i].appid == uid % KSU_PER_USER_RANGE &&
            (!package || !strcmp(erabous_managers[i].package, package))) {
            found = true;
            break;
        }
    }
    read_unlock(&erabous_manager_lock);
    return found;
}

"""
    d = replace_once(d, marker, extra_state + marker)
    d = replace_once(d, '\tbool found = false;\n\n\tif (likely(ksu_is_manager_appid_valid())',
                        '\tbool found = false;\n\n\tif (erabous_manager_authorized(package, uid))\n\t\treturn true;\n\tif (likely(ksu_is_manager_appid_valid())')
    d = replace_once(d, 'if (dynamic_managers[i].uid == appid) {',
                        'if (dynamic_manager_verified[i] && dynamic_managers[i].uid == appid) {')
    d = replace_once(d, '\tif (likely(ksu_is_manager_appid_valid()) && ksu_get_manager_appid() == appid)',
                        '\tif (erabous_manager_authorized(NULL, uid))\n\t\treturn true;\n\tif (likely(ksu_is_manager_appid_valid()) && ksu_get_manager_appid() == appid)')
    # Scan registered dynamic packages too, without trusting their signatures
    # as built-in keys. Dynamic verification uses Nova's own stored identity.
    t = replace_once(t, '\tif (test_extra_pkgs(pkg))\n\t\treturn true;',
        '\tif (test_extra_pkgs(pkg) || (ksu_manager_enabled() && ksu_dynamic_manager_package_registered(pkg)))\n\t\treturn true;')
    t = replace_once(t, '\t\t\tstrcpy(cached_manager_apk_path, candidate_path);\n', '')
    old = r"""			// As soon as we get the manager apk path, we can stop
			stop = 1;

			bool is_manager = is_manager_apk(candidate_path);
			pr_info("Found manager base.apk at path: %s, is_manager: %d\n", candidate_path, is_manager);

			// Only crown if signature verification pass
			if (unlikely(!is_manager))
				goto skip_iterate;

			crown_manager(candidate_path, uid_data);"""
    new = r"""			/* Bind the checked APK to its own packages.list UID. */
			{
				char package[KSU_MAX_PACKAGE_NAME];
				struct uid_data *np;
				if (get_pkg_from_apk_dir_path(package, pos->dirpath) >= 0) {
					list_for_each_entry (np, uid_data, list) {
						if (strcmp(np->package, package))
							continue;
						if ((test_extra_pkgs(package) || !strcmp(package, KSU_PACKAGE_NAME)) &&
						    is_manager_apk(candidate_path)) {
							erabous_manager_add(package, np->uid);
							if (!ksu_is_manager_appid_valid())
								ksu_set_manager_appid(np->uid);
						}
						if (ksu_manager_enabled() && ksu_dynamic_manager_package_registered(package))
							ksu_dynamic_manager_verify_apk(candidate_path, package, np->uid);
						break;
					}
				}
			}
			candidate_path[0] = 0;"""
    t = replace_once(t, old, new)
    # Remove obsolete first-match/cached-primary logic; every update rescans
    # and re-verifies each installed APK and each configured dynamic manager.
    start = t.index('\tif (prune_only)\n\t\tgoto prune;', t.index('static void throne_tracker_fn'))
    end = t.index('\nprune:', start)
    t = t[:start] + r"""	/* Rebuild the union after install, uninstall, config changes and boot. */
	erabous_managers_reset();
	ksu_dynamic_manager_reset_verification();
	ksu_invalidate_manager_uid();
	cached_manager_apk_path[0] = 0;
	search_manager("/data/app", 2, &uid_list);
	if (!ksu_is_manager_appid_valid())
		ksu_sig_fallback_run(&uid_list);
""" + t[end:]
    # crown_manager() is no longer used and would trigger -Wunused-function.
    start = t.index('static void crown_manager(')
    end = t.index('\nstruct data_path {', start)
    t = t[:start] + t[end:]
    t = replace_once(t, '\nprune:\n\t// then prune the allowlist', '\n\t// then prune the allowlist')
    t = replace_once(t, 'static void throne_tracker_fn(bool prune_only)\n{', 'static void throne_tracker_fn(bool prune_only)\n{\n\t(void)prune_only;')
    apk.write_text(a)
    tracker.write_text(t)
    dynamic.write_text(d)


if __name__ == '__main__':
    try:
        main(sys.argv[1], sys.argv[2:])
    except (ValueError, OSError, IndexError) as e:
        print(f'Custom manager compatibility error: {e}', file=sys.stderr)
        sys.exit(1)
