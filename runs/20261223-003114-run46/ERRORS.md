# Erabous Kernel CI - FAILED run #46

- run URL : https://github.com/Nihal-live/Erabous_Kernel/actions/runs/51208077834
- ref     : refs/heads/erabous-perf-tweaks
- commit  : 21816119cd675f1724bc437b16a4ab9d56ac73d2
- date    : 2026-12-23 00:31:14 UTC
- clang   : Neutron clang version 24.0.0git (https://github.com/llvm/llvm-project.git f42c87ba2c70219b1f4ad1f031a5b6a1ea6603fb)

## SukiSU setup log
```
[ksu-nova]   ok: kernel 4.14, defconfig arch/arm64/configs/vendor/xiaomi/miatoll_defconfig
[ksu-nova]   ok: ref 'builtin' -> c776d8abddc2e67a4cfed5f2b6acff0f6869ada1
[ksu-nova]   warn: KSU_REF is a moving ref; pin a commit for reproducible builds
[ksu-nova] fetching SukiSU-Nova (builtin)
[ksu-nova]   ok: SukiSU-Nova checked out at c776d8abddc2e67a4cfed5f2b6acff0f6869ada1
[ksu-builtin] ok: drivers/Makefile + drivers/Kconfig wired
[ksu-nova]   security/selinux/hooks.c: removed 3 CONFIG_KSU_SUSFS block(s), stock code kept
[ksu-nova]   security/selinux/selinuxfs.c: removed 8 CONFIG_KSU_SUSFS block(s), stock code kept
[ksu-builtin] ok: current builtin driver wired to Erabous inline SUSFS hooks (KPM disabled)
```

## Extracted errors (last 300 matches)
```
1059:../include/linux/pm_wakeup.h:26:3: error: "please don't include this file directly"
1062:../include/linux/pm_wakeup.h:87:12: error: incomplete definition of type 'struct device'
1069:../include/linux/pm_wakeup.h:92:12: error: incomplete definition of type 'struct device'
1076:../include/linux/pm_wakeup.h:92:39: error: incomplete definition of type 'struct device'
1082:../drivers/base/power/wakelock_blocker.c:72:3: error: type specifier missing, defaults to 'int' [-Werror,-Wimplicit-int]
1091:../drivers/base/power/wakelock_blocker.c:72:3: error: a parameter list without types is only allowed in a function definition
1098:../drivers/base/power/wakelock_blocker.c:72:3: error: function declared in block scope cannot have 'static' storage class
1105:../drivers/base/power/wakelock_blocker.c:72:3: error: implicit declaration of function '__ratelimit' [-Werror,-Wimplicit-function-declaration]
1112:../drivers/base/power/wakelock_blocker.c:72:3: error: use of undeclared identifier '_rs'
1122:make[4]: *** [../scripts/Makefile.build:365: drivers/base/power/wakelock_blocker.o] Error 1
1123:make[3]: *** [../scripts/Makefile.build:669: drivers/base/power] Error 2
1124:make[2]: *** [../scripts/Makefile.build:669: drivers/base] Error 2
1162:make[1]: *** [/home/runner/work/Erabous_Kernel/Erabous_Kernel/Makefile:1330: drivers] Error 2
1724:make: *** [Makefile:151: sub-make] Error 2
```

## Tail of build log (last 250 lines)
```
  AR      sound/soc/sh/built-in.a
  CC      fs/ext4/resize.o
  AR      sound/soc/sirf/built-in.a
  AR      sound/soc/spear/built-in.a
  AR      sound/soc/sti/built-in.a
  AR      sound/soc/stm/built-in.a
  AR      sound/soc/sunxi/built-in.a
  AR      sound/soc/tegra/built-in.a
  AR      sound/soc/txx9/built-in.a
  AR      sound/soc/ux500/built-in.a
  AR      sound/soc/xtensa/built-in.a
  AR      sound/soc/zte/built-in.a
  AR      sound/soc/snd-soc-core.o
  CC      kernel/sched/sched_avg.o
  AR      fs/f2fs/f2fs.o
  AR      sound/soc/built-in.a
  AR      fs/f2fs/built-in.a
  CC      fs/overlayfs/super.o
  CC      sound/usb/card.o
  CC      fs/overlayfs/namei.o
  CC      fs/ext4/super.o
  CC      kernel/time/clockevents.o
  CC      fs/overlayfs/util.o
  CC      fs/overlayfs/inode.o
  CC      kernel/trace/trace_output.o
  CC      sound/usb/clock.o
  CC      kernel/sched/energy.o
  CC      kernel/time/tick-common.o
  CC      fs/overlayfs/dir.o
  CC      fs/overlayfs/readdir.o
  CC      kernel/trace/trace_seq.o
  CC      kernel/trace/trace_stat.o
  CC      fs/overlayfs/copy_up.o
  CC      sound/usb/endpoint.o
  CC      kernel/time/tick-broadcast.o
  CC      kernel/sched/autogroup.o
  AR      fs/overlayfs/overlay.o
  AR      fs/overlayfs/built-in.a
  AR      sound/x86/built-in.a
  CC      sound/last.o
  CC      kernel/time/tick-broadcast-hrtimer.o
  CC      kernel/freezer.o
  CC      sound/usb/format.o
  CC      kernel/trace/trace_printk.o
  CC      kernel/sched/tune.o
  CC      kernel/time/sched_clock.o
  CC      fs/ext4/symlink.o
  CC      kernel/time/tick-oneshot.o
  CC      kernel/profile.o
  CC      sound/usb/helper.o
  CC      kernel/trace/trace_sched_switch.o
  CC      kernel/time/tick-sched.o
  CC      kernel/sched/cpuacct.o
  CC      fs/ext4/sysfs.o
  CC      sound/usb/mixer.o
  CC      fs/proc/task_mmu.o
  CC      kernel/sched/cpufreq.o
  AR      kernel/time/built-in.a
  CC      kernel/trace/trace_nop.o
  CC      fs/pstore/inode.o
  CC      fs/ext4/xattr.o
  CC      fs/pstore/platform.o
  CC      kernel/sched/cpufreq_schedutil.o
  CC      fs/proc/inode.o
  CC      sound/usb/mixer_quirks.o
  CC      fs/pstore/pmsg.o
  CC      kernel/trace/blktrace.o
  CC      fs/proc/root.o
  CC      fs/proc/base.o
  CC      fs/pstore/ram.o
  CC      sound/usb/mixer_scarlett.o
  CC      kernel/trace/trace_events.o
  CC      kernel/sched/membarrier.o
  CC      fs/ext4/xattr_trusted.o
  CC      sound/usb/mixer_us16x08.o
  CC      fs/proc/generic.o
  CC      fs/pstore/ram_core.o
  CC      fs/proc/array.o
  CC      fs/ext4/xattr_user.o
  CC      kernel/sched/psi.o
  CC      sound/usb/pcm.o
  AR      fs/pstore/pstore.o
  CC      kernel/trace/trace_export.o
  AR      fs/pstore/ramoops.o
  AR      fs/pstore/built-in.a
  CC      fs/quota/dquot.o
  AR      kernel/sched/built-in.a
  CC      fs/proc/fd.o
  CC      fs/ext4/acl.o
  CC      fs/proc/proc_tty.o
  AR      sound/soundcore.o
  CC      sound/usb/proc.o
  CC      kernel/trace/trace_event_perf.o
  CC      fs/ext4/xattr_security.o
  CC      kernel/trace/trace_events_filter.o
  CC      sound/usb/quirks.o
  CC      fs/proc/cmdline.o
  CC      fs/quota/quota_v2.o
  CC      fs/proc/consoles.o
  CC      fs/quota/quota_tree.o
  CC      kernel/trace/trace_events_trigger.o
  CC      fs/ext4/verity.o
  CC      fs/quota/quota.o
  CC      sound/usb/stream.o
  CC      fs/proc/cpuinfo.o
  CC      fs/proc/devices.o
  CC      kernel/trace/bpf_trace.o
  CC      fs/proc/interrupts.o
  CC      kernel/trace/error_report-traces.o
  AR      fs/ext4/ext4.o
  AR      fs/ext4/built-in.a
  CC      fs/ramfs/inode.o
  CC      fs/proc/loadavg.o
  CC      sound/usb/badd.o
  CC      fs/proc/meminfo.o
  CC      fs/quota/kqid.o
  CC      kernel/stacktrace.o
  CC      kernel/trace/power-traces.o
  CC      fs/ramfs/file-mmu.o
  CC      fs/quota/netlink.o
  CC      sound/usb/midi.o
  CC      kernel/futex.o
  AR      fs/ramfs/ramfs.o
  AR      fs/ramfs/built-in.a
  CC      kernel/trace/rpm-traces.o
  CC      fs/proc/stat.o
  AR      sound/usb/6fire/built-in.a
  CC      kernel/smp.o
  CC      fs/proc/uptime.o
  AR      fs/quota/built-in.a
  CC      fs/proc/version.o
  AR      sound/usb/bcd2000/built-in.a
  CC      fs/sdcardfs/dentry.o
  AR      sound/usb/caiaq/built-in.a
  AR      sound/usb/hiface/built-in.a
  AR      sound/usb/misc/built-in.a
  CC      fs/proc/softirqs.o
  AR      sound/usb/usx2y/built-in.a
  CC      sound/usb/usb_audio_qmi_v01.o
  CC      fs/sdcardfs/file.o
  CC      kernel/trace/trace_probe.o
  CC      sound/usb/usb_audio_qmi_svc.o
  CC      fs/proc/namespaces.o
  CC      kernel/module.o
  CC      fs/sdcardfs/inode.o
  CC      kernel/trace/trace_uprobe.o
  CC      fs/sdcardfs/main.o
  CC      fs/sysfs/file.o
  CC      fs/sdcardfs/super.o
  CC      fs/proc/self.o
  CC      fs/sysfs/dir.o
  CC      fs/sdcardfs/lookup.o
  CC      fs/sysfs/symlink.o
  AR      sound/usb/snd-usb-audio.o
  CC      fs/proc/thread_self.o
  AR      sound/usb/snd-usbmidi-lib.o
  AR      sound/usb/built-in.a
  AR      sound/built-in.a
  CC      fs/sysfs/mount.o
  CC      fs/sysfs/group.o
  CC      fs/tracefs/inode.o
  SHIPPED fs/unicode/utf8data.h
  AR      kernel/trace/built-in.a
  CC      fs/unicode/utf8-core.o
  CC      kernel/uid16.o
  CC      fs/sdcardfs/mmap.o
  CC      fs/proc/uid.o
  AR      fs/sysfs/built-in.a
  CC      fs/unicode/utf8-norm.o
  CC      kernel/kallsyms.o
  CC      fs/proc/proc_sysctl.o
  CC      fs/sdcardfs/packagelist.o
  AR      fs/tracefs/tracefs.o
  AR      fs/tracefs/built-in.a
  AR      fs/unicode/unicode.o
  CC      fs/verity/enable.o
  AR      fs/unicode/built-in.a
  CC      kernel/compat.o
  CC      fs/proc/proc_net.o
  CC      fs/sdcardfs/derived_perm.o
  CC      fs/verity/hash_algs.o
  CC      fs/proc/kmsg.o
  CC      fs/eventpoll.o
  CC      fs/verity/init.o
  CC      fs/anon_inodes.o
  CC      fs/verity/measure.o
  CC      fs/proc/page.o
  CC      kernel/utsname.o
  CC      kernel/user_namespace.o
  CC      fs/signalfd.o
  CC      fs/verity/open.o
  AR      fs/proc/proc.o
  CC      kernel/pid_namespace.o
  AR      fs/proc/built-in.a
  CC      fs/timerfd.o
  CC      fs/verity/verify.o
  CC      fs/verity/signature.o
  AR      fs/sdcardfs/sdcardfs.o
  AR      fs/sdcardfs/built-in.a
  CC      fs/eventfd.o
  AR      fs/verity/built-in.a
  CC      fs/userfaultfd.o
  GZIP    kernel/config_data.gz
  CC      fs/aio.o
  CC      fs/locks.o
  CC      kernel/stop_machine.o
  CC      fs/compat.o
  CC      kernel/audit.o
  CC      fs/compat_ioctl.o
  CC      fs/binfmt_script.o
  CC      fs/binfmt_elf.o
  CC      kernel/auditfilter.o
  CC      fs/compat_binfmt_elf.o
  CC      fs/mbcache.o
  CC      fs/posix_acl.o
  CC      kernel/auditsc.o
  CC      fs/coredump.o
  CC      fs/drop_caches.o
  CC      fs/dcookies.o
  CC      kernel/audit_watch.o
  CC      kernel/audit_fsnotify.o
  CC      kernel/audit_tree.o
  CC      kernel/seccomp.o
  CC      kernel/utsname_sysctl.o
  CC      kernel/taskstats.o
  AR      fs/built-in.a
  CC      kernel/tsacct.o
  CC      kernel/tracepoint.o
  CC      kernel/irq_work.o
  CC      kernel/cpu_pm.o
  CC      kernel/jump_label.o
  CC      kernel/memremap.o
  CHK     kernel/config_data.h
  UPD     kernel/config_data.h
  CC      kernel/configs.o
  AR      kernel/built-in.a
make[1]: Leaving directory '/home/runner/work/Erabous_Kernel/Erabous_Kernel/out'
make: *** [Makefile:151: sub-make] Error 2
Cacheable calls:   93310 / 99224 (94.04%)
  Hits:            87092 / 93310 (93.34%)
    Direct:        48622 / 87092 (55.83%)
    Preprocessed:  38470 / 87092 (44.17%)
  Misses:           6218 / 93310 ( 6.66%)
Uncacheable calls:  5836 / 99224 ( 5.88%)
Errors:               78 / 99224 ( 0.08%)
Local storage:
  Cache size (GB):   0.3 /   4.0 ( 7.49%)
  Hits:            87092 / 93310 (93.34%)
  Misses:           6218 / 93310 ( 6.66%)
 Kernel build failed (make exit code 2)
```
