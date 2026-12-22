/*
 * Author: Park Ju Hyung aka arter97 <qkrwngud825@gmail.com>
 *
 * Copyright 2015 Park Ju Hyung
 *
 * This software is licensed under the terms of the GNU General Public
 * License version 2, as published by the Free Software Foundation, and
 * may be copied, distributed, and modified under those terms.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 */

/*
 * Adreno idler - Idling algorithm,
 * an efficient workaround for msm-adreno-tz's overheads.
 *
 * Main goal is to lower the power consumption while maintaining
 * high-performance.
 *
 * Since msm-adreno-tz tends to *not* use the lowest frequency even on idle,
 * Adreno idler replaces msm-adreno-tz's algorithm when it comes to
 * calculating idle frequency (mostly by ondemand's method).
 * The higher frequencies are not touched with this algorithm, so high-demanding
 * games will (most likely) not suffer from worsened performance.
 *
 * The additional idle_lasttime detects if the last idlewaitms were idle
 * before ramping down the frequency, to prevent micro-lags on scrolling or
 * playing games.
 *
 * Ported to the msm-4.14 devfreq msm-adreno-tz governor.
 */

#include <linux/module.h>
#include <linux/devfreq.h>
#include <linux/ktime.h>
#include <linux/msm_adreno_devfreq.h>

#define ADRENO_IDLER_MAJOR_VERSION 1
#define ADRENO_IDLER_MINOR_VERSION 0

/* stats.busy_time threshold for determining if the given workload is idle.
 * Any workload higher than this will be treated as non-idle workload,
 * meaning the higher it gets, the slower & low-power it would get.
 */
static int idleworkload = 5000;
module_param_named(adreno_idler_idleworkload, idleworkload, int, 0664);

/* Time to wait for entering idle, measured in milliseconds.
 * This implementation is to prevent micro-lags on scrolling or playing games,
 * meaning the lower it gets, the slower & low-power it would get.
 */
static int idlewaitms = 500;
module_param_named(adreno_idler_idlewaitms, idlewaitms, int, 0664);

/* Taken from ondemand */
static int downdifferenctial = 20;
module_param_named(adreno_idler_downdifferenctial, downdifferenctial, int, 0664);

/* Master switch to activate whole routine */
static int adreno_idler_active = 1;
module_param_named(adreno_idler_active, adreno_idler_active, int, 0664);

static u64 idle_lasttime;

/*
 * Returns 1 when the idler already decided on a frequency (caller bails out),
 * 0 when the normal msm-adreno-tz algorithm should continue.
 */
int adreno_idler(struct devfreq_dev_status *stats, struct devfreq *devfreq,
		 unsigned long *freq)
{
	int max_state;

	if (!adreno_idler_active)
		return 0;

	max_state = devfreq->profile->max_state;
	if (max_state < 2)
		return 0;

	if (stats->busy_time < idleworkload) {
		/* busy_time >= idleworkload is a non-idle workload. */
		if (!idle_lasttime)
			idle_lasttime = ktime_to_ms(ktime_get());
		if (*freq == devfreq->profile->freq_table[max_state - 1]) {
			/* Already at the lowest frequency; nothing to do. */
			return 1;
		}
		if (idle_lasttime + idlewaitms <= ktime_to_ms(ktime_get()) &&
		    stats->total_time &&
		    stats->busy_time * 100 <
				stats->total_time * downdifferenctial) {
			/* We have been idle for idlewaitms; ramp down now. */
			*freq = devfreq->profile->freq_table[max_state - 1];
			return 1;
		}
	} else {
		/*
		 * msm-adreno-tz does not use the lowest frequency here.
		 * Mimic that by bumping up to the second lowest level and
		 * let the rest of the algorithm pick the right frequency.
		 */
		idle_lasttime = 0;
		*freq = devfreq->profile->freq_table[max_state - 2];
	}

	return 0;
}
EXPORT_SYMBOL(adreno_idler);

static int __init adreno_idler_init(void)
{
	pr_info("adreno_idler: version %d.%d by arter97\n",
		ADRENO_IDLER_MAJOR_VERSION, ADRENO_IDLER_MINOR_VERSION);

	return 0;
}
subsys_initcall(adreno_idler_init);

static void __exit adreno_idler_exit(void)
{
}

module_exit(adreno_idler_exit);

MODULE_AUTHOR("Park Ju Hyung <qkrwngud825@gmail.com>");
MODULE_DESCRIPTION("'adreno_idler - A powersaver for Adreno TZ Control idle algorithm for Adreno GPU series'");
MODULE_LICENSE("GPL");
