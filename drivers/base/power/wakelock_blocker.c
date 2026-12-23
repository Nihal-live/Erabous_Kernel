// SPDX-License-Identifier: GPL-2.0
/*
 * Wakeup source (wakelock) blocker
 *
 * Lets userspace block selected kernel wakeup sources by name so they cannot
 * keep the system awake.  Blocked sources still exist and still have their
 * statistics updated, but activating them is a no-op.
 *
 * Sysfs interface:
 *   /sys/module/wakelock_blocker/parameters/wakelock_blocker
 *     Whitespace/newline separated list of wakeup source names to block.
 *     Write an empty string to clear the list.
 *
 *   /sys/module/wakelock_blocker/parameters/wakelock_blocker_debug
 *     When 1, log every blocked activation (rate limited).
 *
 * Example:
 *   echo "qcom_rx_wakelock IPA_WS" > .../wakelock_blocker
 *   echo "" > .../wakelock_blocker
 */

#define pr_fmt(fmt) "wakelock_blocker: " fmt

#include <linux/device.h>
#include <linux/export.h>
#include <linux/init.h>
#include <linux/kernel.h>
#include <linux/mm.h>
#include <linux/module.h>
#include <linux/moduleparam.h>
#include <linux/ratelimit.h>
#include <linux/spinlock.h>
#include <linux/string.h>

#define WAKELOCK_BLOCKER_MAX_LIST	1024
#define WAKELOCK_BLOCKER_MAX_NAMES	32

static char blocker_list[WAKELOCK_BLOCKER_MAX_LIST];
static char *blocked_names[WAKELOCK_BLOCKER_MAX_NAMES];
static int blocked_count;
static DEFINE_SPINLOCK(blocker_lock);

static bool wakelock_blocker_debug;

static bool __wakelock_name_is_delim(char c)
{
	return c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == ';';
}

/**
 * wakelock_blocker_is_blocked - check whether a wakeup source is blocked
 * @name: wakeup source name
 *
 * Safe to call from atomic/interrupt context.
 */
bool wakelock_blocker_is_blocked(const char *name)
{
	unsigned long flags;
	bool blocked = false;
	int i;

	if (!name || !READ_ONCE(blocked_count))
		return false;

	spin_lock_irqsave(&blocker_lock, flags);
	for (i = 0; i < blocked_count; i++) {
		if (strcmp(name, blocked_names[i]) == 0) {
			blocked = true;
			break;
		}
	}
	if (blocked && wakelock_blocker_debug)
		pr_info_ratelimited("blocked wakeup source '%s'\n", name);
	spin_unlock_irqrestore(&blocker_lock, flags);

	return blocked;
}
EXPORT_SYMBOL_GPL(wakelock_blocker_is_blocked);

static int set_blocker_list(const char *val, const struct kernel_param *kp)
{
	unsigned long flags;
	char *p, *name;
	int count = 0;

	if (!val)
		return -EINVAL;

	spin_lock_irqsave(&blocker_lock, flags);

	strlcpy(blocker_list, val, sizeof(blocker_list));
	p = blocker_list;

	while (*p && count < WAKELOCK_BLOCKER_MAX_NAMES) {
		while (*p && __wakelock_name_is_delim(*p))
			p++;
		if (!*p)
			break;

		name = p;
		while (*p && !__wakelock_name_is_delim(*p))
			p++;
		if (*p)
			*p++ = '\0';

		blocked_names[count++] = name;
	}

	blocked_count = count;
	spin_unlock_irqrestore(&blocker_lock, flags);

	return 0;
}

static int get_blocker_list(char *buffer, const struct kernel_param *kp)
{
	unsigned long flags;
	int len;

	spin_lock_irqsave(&blocker_lock, flags);
	len = scnprintf(buffer, PAGE_SIZE, "%s", blocker_list);
	spin_unlock_irqrestore(&blocker_lock, flags);

	return len;
}

static const struct kernel_param_ops blocker_list_ops = {
	.set = set_blocker_list,
	.get = get_blocker_list,
};

module_param_cb(wakelock_blocker, &blocker_list_ops, NULL, 0644);
MODULE_PARM_DESC(wakelock_blocker,
		 "Whitespace separated list of wakeup sources to block");

module_param(wakelock_blocker_debug, bool, 0644);
MODULE_PARM_DESC(wakelock_blocker_debug,
		 "Log blocked wakeup sources (rate limited)");

static int __init wakelock_blocker_init(void)
{
	blocked_count = 0;
	blocker_list[0] = '\0';
	return 0;
}

module_init(wakelock_blocker_init);
MODULE_LICENSE("GPL v2");
MODULE_DESCRIPTION("Wakeup source (wakelock) blocker");
