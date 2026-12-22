# Erabous Kernel CI - FAILED run #40

- run URL : https://github.com/Nihal-live/Erabous_Kernel/actions/runs/51171031296
- ref     : refs/heads/erabous-perf-tweaks
- commit  : bbf2debd9c98d65a8d14b8cb82f6d641fea77efa
- date    : 2026-12-22 21:15:37 UTC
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
1793:../drivers/cpufreq/cpufreq_interactive.c:1337:29: error: use of undeclared identifier 'TRANSITION_LATENCY_LIMIT'
1798:make[3]: *** [../scripts/Makefile.build:364: drivers/cpufreq/cpufreq_interactive.o] Error 1
1799:make[2]: *** [../scripts/Makefile.build:669: drivers/cpufreq] Error 2
1800:make[1]: *** [/home/runner/work/Erabous_Kernel/Erabous_Kernel/Makefile:1330: drivers] Error 2
1961:make: *** [Makefile:151: sub-make] Error 2
```

## Tail of build log (last 250 lines)
```
  CC      drivers/clk/qcom/mdss/mdss-dp-pll-7nm-util.o
  CC      drivers/cpufreq/cpufreq_times.o
  CC      techpack/audio/4.0/asoc/codecs/wcd-dsp-mgr.o
  CC      kernel/audit_tree.o
  CC      drivers/clk/qcom/mdss/mdss-dsi-pll-28lpm.o
  CC      drivers/cpufreq/cpufreq_performance.o
  CC      fs/notify/mark.o
  CC      techpack/audio/4.0/dsp/q6audio-v2.o
  CC      techpack/audio/4.0/asoc/codecs/audio-ext-clk-up.o
  CC      drivers/clk/qcom/mdss/mdss-dsi-pll-28nm-util.o
  CC      drivers/cpufreq/cpufreq_powersave.o
  CC      techpack/audio/4.0/asoc/codecs/msm_stub.o
  CC      kernel/seccomp.o
  CC      fs/notify/fdinfo.o
  CC      techpack/audio/4.0/dsp/q6voice.o
  CC      drivers/cpufreq/cpufreq_userspace.o
  CC      drivers/clk/qcom/mdss/mdss-dsi-pll-14nm.o
  CC      techpack/audio/4.0/asoc/codecs/wcd-mbhc-v2.o
  CC      fs/notify/dnotify/dnotify.o
  CC      drivers/cpufreq/cpufreq_ondemand.o
  CC      kernel/utsname_sysctl.o
  CC      techpack/audio/4.0/asoc/codecs/wcd-mbhc-adc.o
  CC      techpack/audio/4.0/dsp/q6core.o
  CC      drivers/clk/qcom/mdss/mdss-dsi-pll-14nm-util.o
  CC      kernel/taskstats.o
  AR      fs/notify/dnotify/built-in.a
  AR      fs/notify/fanotify/built-in.a
  CC      fs/notify/inotify/inotify_fsnotify.o
  CC      drivers/clk/qcom/mdss/mdss-dp-pll-14nm.o
  CC      techpack/audio/4.0/asoc/codecs/msm_hdmi_codec_rx.o
  CC      fs/notify/inotify/inotify_user.o
  CC      techpack/audio/4.0/dsp/q6common.o
  CC      kernel/tsacct.o
  AR      techpack/audio/4.0/asoc/codecs/wcd_core_dlkm.o
  CC      drivers/cpufreq/cpufreq_conservative.o
  CC      drivers/clk/qcom/mdss/mdss-hdmi-pll-28lpm.o
  CC      techpack/audio/4.0/dsp/rtac.o
  AR      techpack/audio/4.0/asoc/codecs/wcd9xxx_dlkm.o
  AR      techpack/audio/4.0/asoc/codecs/stub_dlkm.o
  AR      fs/notify/inotify/built-in.a
  AR      fs/notify/built-in.a
  CC      kernel/tracepoint.o
  AR      techpack/audio/4.0/asoc/codecs/mbhc_dlkm.o
  AR      techpack/audio/4.0/asoc/codecs/hdmi_dlkm.o
  CC      fs/overlayfs/super.o
  CC      drivers/clk/qcom/mdss/mdss-dsi-pll-12nm.o
  AR      techpack/audio/4.0/asoc/codecs/built-in.a
  CC      techpack/audio/4.0/asoc/msm-compress-q6-v2.o
  CC      kernel/irq_work.o
  CC      techpack/audio/4.0/dsp/q6lsm.o
  CC      fs/overlayfs/namei.o
  CC      drivers/clk/qcom/mdss/mdss-dsi-pll-12nm-util.o
  CC      drivers/cpufreq/cpufreq_interactive.o
  CC      fs/overlayfs/util.o
  CC      kernel/cpu_pm.o
  CC      techpack/audio/4.0/asoc/msm-dai-fe.o
  CC      techpack/audio/4.0/dsp/adsp_err.o
  AR      drivers/clk/qcom/mdss/built-in.a
  AR      drivers/clk/qcom/clk-qcom.o
  CC      kernel/jump_label.o
  CC      techpack/audio/4.0/dsp/msm_audio_ion.o
  AR      drivers/clk/qcom/built-in.a
  AR      drivers/clk/built-in.a
  CC      fs/overlayfs/inode.o
  CC      techpack/stub/stub.o
  CC      techpack/audio/4.0/asoc/msm-dai-q6-hdmi-v2.o
  AR      techpack/stub/built-in.a
  CC      techpack/audio/4.0/dsp/avtimer.o
  CC      kernel/memremap.o
../drivers/cpufreq/cpufreq_interactive.c:1337:29: error: use of undeclared identifier 'TRANSITION_LATENCY_LIMIT'
 1337 |                 .max_transition_latency = TRANSITION_LATENCY_LIMIT,
      |                                           ^~~~~~~~~~~~~~~~~~~~~~~~
1 error generated.
  CC      fs/overlayfs/dir.o
make[3]: *** [../scripts/Makefile.build:364: drivers/cpufreq/cpufreq_interactive.o] Error 1
make[2]: *** [../scripts/Makefile.build:669: drivers/cpufreq] Error 2
make[1]: *** [/home/runner/work/Erabous_Kernel/Erabous_Kernel/Makefile:1330: drivers] Error 2
make[1]: *** Waiting for unfinished jobs....
  CC      techpack/audio/4.0/ipc/apr.o
  CC      techpack/audio/4.0/asoc/msm-dai-q6-v2.o
  CC      techpack/audio/4.0/ipc/apr_v2.o
  CC      fs/proc/task_mmu.o
  CC      techpack/audio/4.0/dsp/q6_init.o
  CC      fs/overlayfs/readdir.o
  CC      techpack/audio/4.0/dsp/digital-cdc-rsc-mgr.o
  CC      techpack/audio/4.0/ipc/apr_tal_rpmsg.o
  CHK     kernel/config_data.h
  UPD     kernel/config_data.h
  CC      kernel/configs.o
  CC      techpack/audio/4.0/asoc/msm-dai-stub-v2.o
  CC      fs/proc/inode.o
  CC      fs/overlayfs/copy_up.o
  CC      techpack/audio/4.0/dsp/adsp-loader.o
  AR      techpack/audio/4.0/ipc/apr_dlkm.o
  AR      techpack/audio/4.0/ipc/built-in.a
  CC      fs/proc/root.o
  CC      techpack/audio/4.0/asoc/msm-lsm-client.o
  AR      fs/overlayfs/overlay.o
  AR      fs/overlayfs/built-in.a
  AR      kernel/built-in.a
  CC      techpack/audio/4.0/asoc/msm-pcm-afe-v2.o
  CC      fs/pstore/inode.o
  CC      techpack/audio/4.0/soc/pinctrl-lpi.o
  CC      techpack/audio/4.0/dsp/audio_pdr.o
  CC      fs/proc/base.o
  CC      fs/quota/dquot.o
  CC      techpack/audio/4.0/asoc/msm-pcm-dtmf-v2.o
  CC      techpack/audio/4.0/dsp/audio_notifier.o
  CC      fs/pstore/platform.o
  CC      techpack/audio/4.0/soc/regmap-swr.o
  CC      techpack/audio/4.0/dsp/audio_ssr.o
  CC      fs/proc/generic.o
  CC      fs/pstore/pmsg.o
  AR      techpack/audio/4.0/dsp/q6_dlkm.o
  CC      fs/quota/quota_v2.o
  AR      techpack/audio/4.0/dsp/adsp_loader_dlkm.o
  CC      techpack/audio/4.0/asoc/msm-pcm-hostless.o
  CC      fs/proc/array.o
  AR      techpack/audio/4.0/dsp/q6_pdr_dlkm.o
  CC      techpack/audio/4.0/soc/soundwire.o
  AR      techpack/audio/4.0/dsp/q6_notifier_dlkm.o
  CC      fs/pstore/ram.o
  AR      techpack/audio/4.0/dsp/built-in.a
  CC      fs/proc/fd.o
  CC      fs/quota/quota_tree.o
  CC      techpack/audio/4.0/soc/snd_event.o
  CC      techpack/audio/4.0/asoc/msm-pcm-host-voice-v2.o
  CC      fs/pstore/ram_core.o
  CC      fs/quota/quota.o
  CC      fs/ramfs/inode.o
  CC      techpack/audio/4.0/soc/swr-mstr-ctrl.o
  CC      fs/proc/proc_tty.o
  CC      techpack/audio/4.0/asoc/msm-pcm-loopback-v2.o
  AR      fs/pstore/pstore.o
  AR      fs/pstore/ramoops.o
  AR      fs/pstore/built-in.a
  CC      fs/ramfs/file-mmu.o
  CC      fs/quota/kqid.o
  AR      techpack/audio/4.0/soc/pinctrl_lpi_dlkm.o
  CC      fs/sdcardfs/dentry.o
  CC      fs/proc/cmdline.o
  AR      techpack/audio/4.0/soc/swr_dlkm.o
  AR      techpack/audio/4.0/soc/snd_event_dlkm.o
  AR      techpack/audio/4.0/soc/swr_ctrl_dlkm.o
  CC      fs/sdcardfs/file.o
  CC      fs/quota/netlink.o
  AR      techpack/audio/4.0/soc/built-in.a
  CC      techpack/audio/4.0/asoc/msm-pcm-q6-noirq.o
  CC      fs/proc/consoles.o
  AR      fs/ramfs/ramfs.o
  CC      fs/sdcardfs/inode.o
  AR      fs/ramfs/built-in.a
  CC      techpack/audio/4.0/asoc/msm-pcm-q6-v2.o
  CC      fs/proc/cpuinfo.o
  AR      fs/quota/built-in.a
  CC      fs/proc/devices.o
  CC      techpack/audio/4.0/asoc/msm-pcm-routing-v2.o
  CC      fs/sdcardfs/main.o
  CC      fs/sysfs/file.o
  CC      fs/proc/interrupts.o
  CC      fs/proc/loadavg.o
  CC      fs/sdcardfs/super.o
  CC      fs/tracefs/inode.o
  CC      techpack/audio/4.0/asoc/msm-pcm-voice-v2.o
  CC      fs/sysfs/dir.o
  CC      fs/sdcardfs/lookup.o
  CC      fs/sysfs/symlink.o
  CC      fs/proc/meminfo.o
  AR      fs/tracefs/tracefs.o
  SHIPPED fs/unicode/utf8data.h
  CC      fs/unicode/utf8-core.o
  CC      techpack/audio/4.0/asoc/msm-pcm-voip-v2.o
  AR      fs/tracefs/built-in.a
  CC      fs/sdcardfs/mmap.o
  CC      fs/verity/enable.o
  CC      fs/proc/stat.o
  CC      fs/sysfs/mount.o
  CC      fs/unicode/utf8-norm.o
  CC      fs/sdcardfs/packagelist.o
  CC      fs/sysfs/group.o
  CC      techpack/audio/4.0/asoc/msm-transcode-loopback-q6-v2.o
  AR      fs/unicode/unicode.o
  AR      fs/unicode/built-in.a
  CC      fs/eventpoll.o
  CC      fs/verity/hash_algs.o
  CC      fs/proc/uptime.o
  AR      fs/sysfs/built-in.a
  CC      fs/sdcardfs/derived_perm.o
  CC      fs/proc/version.o
  CC      techpack/audio/4.0/asoc/platform_init.o
  CC      fs/verity/init.o
  CC      fs/anon_inodes.o
  CC      techpack/audio/4.0/asoc/msm-pcm-routing-devdep.o
  CC      fs/verity/measure.o
  CC      fs/proc/softirqs.o
  CC      techpack/audio/4.0/asoc/msm-qti-pp-config.o
  CC      fs/signalfd.o
  CC      fs/verity/open.o
  CC      fs/proc/namespaces.o
  CC      fs/verity/verify.o
  CC      techpack/audio/4.0/asoc/kona.o
  CC      fs/timerfd.o
  CC      fs/proc/self.o
  CC      fs/proc/thread_self.o
  CC      fs/verity/signature.o
  AR      techpack/audio/4.0/asoc/platform_dlkm.o
  CC      fs/eventfd.o
  AR      techpack/audio/4.0/asoc/machine_dlkm.o
  CC      fs/proc/uid.o
  AR      fs/verity/built-in.a
  CC      fs/proc/proc_sysctl.o
  AR      techpack/audio/4.0/asoc/built-in.a
  CC      fs/userfaultfd.o
  AR      techpack/audio/4.0/built-in.a
  AR      techpack/audio/built-in.a
  AR      techpack/built-in.a
  CC      fs/proc/proc_net.o
  CC      fs/aio.o
  CC      fs/proc/kmsg.o
  CC      fs/locks.o
  CC      fs/compat.o
  AR      fs/sdcardfs/sdcardfs.o
  AR      fs/sdcardfs/built-in.a
  CC      fs/compat_ioctl.o
  CC      fs/proc/page.o
  CC      fs/binfmt_script.o
  CC      fs/binfmt_elf.o
  CC      fs/compat_binfmt_elf.o
  CC      fs/mbcache.o
  CC      fs/posix_acl.o
  AR      fs/proc/proc.o
  CC      fs/coredump.o
  AR      fs/proc/built-in.a
  CC      fs/drop_caches.o
  CC      fs/dcookies.o
  AR      fs/built-in.a
make[1]: Leaving directory '/home/runner/work/Erabous_Kernel/Erabous_Kernel/out'
make: *** [Makefile:151: sub-make] Error 2
Cacheable calls:   80713 / 85746 (94.13%)
  Hits:            75182 / 80713 (93.15%)
    Direct:        46695 / 75182 (62.11%)
    Preprocessed:  28487 / 75182 (37.89%)
  Misses:           5531 / 80713 ( 6.85%)
Uncacheable calls:  4967 / 85746 ( 5.79%)
Errors:               66 / 85746 ( 0.08%)
Local storage:
  Cache size (GB):   0.3 /   4.0 ( 6.67%)
  Hits:            75182 / 80713 (93.15%)
  Misses:           5531 / 80713 ( 6.85%)
 Kernel build failed (make exit code 2)
```
