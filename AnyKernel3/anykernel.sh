### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers
## Erabous Kernel installer layout

### AnyKernel setup
# global properties
properties() { '
kernel.string=Erabous Kernel v1.0.0 by Nihal-live
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=miatoll
device.name2=curtana
device.name3=joyeuse
device.name4=excalibur
device.name5=gram
supported.versions=11-17
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties


# boot shell variables
BLOCK=/dev/block/sde51
IS_SLOT_DEVICE=0
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh;


### Erabous settings (edit here)
KEEP_BACKUPS=5                      # how many backup sets to keep
BACKUP_NAME=Erabous-Backup          # folder created on internal storage
MIN_FREE_KB=150000                  # skip backup (with a warning) below this

### Erabous helpers
BK_DIR="";

# Make sure /data is available (recovery may not have mounted it yet).
ensure_data() {
	mountpoint -q /data && return 0;
	mount /data >/dev/null 2>&1;
	mountpoint -q /data;
}

# Dump one partition by name into $BK_DIR. Return 0 = ok, 1 = failed, 2 = no such partition.
backup_part() {
	local part=$1 src=/dev/block/by-name/$1;
	[ -e "$src" ] || return 2;
	dd if="$src" of="$BK_DIR/$part.img" >/dev/null 2>&1 && [ -s "$BK_DIR/$part.img" ] && return 0;
	rm -f "$BK_DIR/$part.img";
	return 1;
}

# Timestamped, checksummed backup set with a restore note. Never aborts the flash.
make_backup() {
	local base free ts p rc n;

	if ! ensure_data; then
		ui_print "  [!] /data not available - backup skipped";
		return 1;
	fi;

	base=/sdcard;
	[ -d "$base" ] && [ -w "$base" ] || base=/data/media/0;
	[ -d "$base" ] || { ui_print "  [!] No internal storage - backup skipped"; return 1; };

	free=$(df -k "$base" 2>/dev/null | awk 'NR==2{print $4}');
	case "$free" in
		''|*[!0-9]*) ;;
		*) if [ "$free" -lt "$MIN_FREE_KB" ]; then
			ui_print "  [!] Low storage ($((free / 1024)) MB free) - backup skipped";
			return 1;
		fi;;
	esac;

	ts=$(date +%Y%m%d-%H%M%S 2>/dev/null) || ts=$(date +%s);
	BK_DIR="$base/$BACKUP_NAME/$ts";
	mkdir -p "$BK_DIR" 2>/dev/null || { ui_print "  [!] Cannot create backup folder - skipped"; BK_DIR=""; return 1; };

	n=0;
	for p in boot dtbo vbmeta; do
		backup_part $p; rc=$?;
		case $rc in
			0) n=$((n + 1)); ui_print "  • Backing up $p $(printf '%*s' $((14 - ${#p})) '' | tr ' ' '.') OK";;
			1) ui_print "  [!] Backup of $p failed";;
			2) [ $p != vbmeta ] && ui_print "  [!] Partition $p not found";;
		esac;
		[ $p = boot ] && [ $rc != 0 ] && BOOT_BACKUP_FAILED=1;
	done;

	if [ $n -eq 0 ]; then
		rmdir "$BK_DIR" 2>/dev/null;
		BK_DIR="";
		return 1;
	fi;

	# integrity list, so a restore can be verified
	if command -v sha256sum >/dev/null 2>&1; then
		( cd "$BK_DIR" && sha256sum *.img > SHA256SUMS 2>/dev/null );
	fi;

	cat > "$BK_DIR/RESTORE.txt" <<RESTORE
Erabous Kernel backup - $ts
Restore from a recovery terminal (or root shell) if the new kernel misbehaves:

  dd if=$BK_DIR/boot.img  of=/dev/block/by-name/boot
  dd if=$BK_DIR/dtbo.img  of=/dev/block/by-name/dtbo
  dd if=$BK_DIR/vbmeta.img of=/dev/block/by-name/vbmeta   (only if vbmeta.img exists)

Verify first with:  cd $BK_DIR && sha256sum -c SHA256SUMS
RESTORE

	# legacy copies, same names older releases used
	[ -s "$BK_DIR/boot.img" ] && cp -f "$BK_DIR/boot.img" "$base/backup_boot.img" 2>/dev/null;
	[ -s "$BK_DIR/dtbo.img" ] && cp -f "$BK_DIR/dtbo.img" "$base/backup_dtbo.img" 2>/dev/null;

	# keep only the newest $KEEP_BACKUPS sets
	ls -1d "$base/$BACKUP_NAME"/*/ 2>/dev/null | sort -r | tail -n +$((KEEP_BACKUPS + 1)) | while read -r old; do
		rm -rf "$old";
	done;
	return 0;
}


### Banner
ui_print " ";
ui_print "  ╔═══════════════════════════════╗";
ui_print "  ║        ERABOUS  KERNEL        ║";
ui_print "  ╚═══════════════════════════════╝";
ui_print "  Device     : miatoll (A11 - A17)";
ui_print "  Kernel     : Linux 4.14.357 (5.15.207)";
ui_print "  Root       : SukiSU-Nova + SUSFS + KPM";
ui_print "  Maintainer : Nihal-live";
ui_print "  ─────────────────────────────────";
ui_print " ";

### Backup (never blocks the install)
BOOT_BACKUP_FAILED=0;
make_backup;
BACKUP_RC=$?;
if [ "$BOOT_BACKUP_FAILED" = 1 ]; then
	ui_print "  [!] Boot backup failed - make sure you have a stock/previous boot image handy";
fi;
ui_print " ";

## AnyKernel install

split_boot || abort "split_boot failed";
ui_print "  • Unpacking boot image ......... OK";

flash_boot || abort "flash_boot failed";
ui_print "  • Flashing kernel & dtb ........ OK";

flash_generic dtbo || abort "flash_dtbo failed";
ui_print "  • Flashing dtbo ................ OK";

# keep the recovery log next to the backup: useful if the first boot goes wrong
[ -n "$BK_DIR" ] && cp -f /tmp/recovery.log "$BK_DIR/install.log" 2>/dev/null;

ui_print " ";
ui_print "  ─────────────────────────────────";
if [ -n "$BK_DIR" ]; then
	ui_print "  Done. Backup: ${BK_DIR#/data/media/0}";
	ui_print "  Restore steps are in RESTORE.txt there.";
else
	ui_print "  Done. (No backup was saved.)";
fi;
ui_print "  Reboot, then install the SukiSU-Nova manager.";
ui_print " ";

## end install
