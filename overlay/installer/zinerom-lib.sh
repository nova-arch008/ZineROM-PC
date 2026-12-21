# ZineROM PC installer safety library (sourced by the patched Android-x86 installer)
# License: GPL-2.0-only
#
# Rules:
#  - Install only to a dedicated Linux (ext2/ext3/ext4 or empty) partition.
#  - Refuse NTFS/FAT/exFAT/BitLocker/LUKS/LVM/swap and EFI System Partitions.
#  - Refuse partitions smaller than ZINEROM_MIN_PARTITION_GB (32 GB).
#  - Never run AUTO_INSTALL or automatic partitioning.
#  - Never format a partition without a second explicit confirmation.
#  - Require the user to type INSTALL (exact, capital letters) before any write.

ZINEROM_MIN_PARTITION_GB="${ZINEROM_MIN_PARTITION_GB:-32}"
ZINEROM_MAX_PARTITION_GB="${ZINEROM_MAX_PARTITION_GB:-128}"
ZINEROM_RECOMMENDED_PARTITION_GB="${ZINEROM_RECOMMENDED_PARTITION_GB:-80-90}"
ZINEROM_REFUSAL=""
ZINEROM_WARN=""

zinerom_refuse() {
	ZINEROM_REFUSAL="$1"
	return 1
}

zinerom_last_refusal() {
	printf '%s' "$ZINEROM_REFUSAL"
}

# zinerom_gb <bytes> -> "85.0 GB"
zinerom_gb() {
	awk -v b="${1:-0}" 'BEGIN { printf "%.1f GB", b / 1073741824 }'
}

# zinerom_check_values <fstype> <parttype> <size_bytes>
# Pure decision function. Returns 0 if the target may be used (ZINEROM_WARN may
# hold a note), 1 with the reason in ZINEROM_REFUSAL otherwise.
zinerom_check_values() {
	_fs=$(printf '%s' "${1:-}" | tr 'A-Z' 'a-z')
	_pt=$(printf '%s' "${2:-}" | tr 'A-Z' 'a-z' | sed 's/^0x//' | tr -d ' ')
	_size="${3:-}"
	ZINEROM_REFUSAL=""
	ZINEROM_WARN=""

	case "$_fs" in
		ntfs|ntfs3|fuseblk|vfat|fat|fat12|fat16|fat32|exfat|msdos)
			zinerom_refuse "Refused: filesystem '$_fs' is a Windows/FAT filesystem. ZineROM PC never touches Windows partitions."
			return 1
			;;
		bitlocker|crypto_luks|lvm2_member|linux_raid_member|zfs_member|swap|iso9660|udf|hfsplus|apfs)
			zinerom_refuse "Refused: filesystem '$_fs' is not a plain Linux data partition."
			return 1
			;;
	esac

	case "$_pt" in
		c12a7328-f81f-11d2-ba4b-00a0c93ec93b|ef|ef00|efi)
			zinerom_refuse "Refused: partition is an EFI System Partition (ESP). The ESP is never used as the install target."
			return 1
			;;
		07|0b|0c|27|de94bba4-06d1-4d40-a16a-bfd50179d6ac|e3c9e316-0b5c-4db8-817d-f92df00215ae|e6d6d379-f507-44c2-a23c-238f2a3df928|0657fd6d-a4ab-43c4-84e5-0933c84b4f4f|8e79-3d69d8477de4)
			zinerom_refuse "Refused: partition type '$_pt' is a Windows (NTFS/FAT), Microsoft reserved/recovery, LVM or swap partition. It is not a dedicated Linux data partition."
			return 1
			;;
	esac

	case "$_fs" in
		""|ext2|ext3|ext4) ;;
		*)
			zinerom_refuse "Refused: filesystem '$_fs' is not ext2/ext3/ext4 or empty. Only a dedicated Linux partition is accepted."
			return 1
			;;
	esac

	case "$_size" in
		''|*[!0-9]*)
			zinerom_refuse "Refused: cannot read the partition size."
			return 1
			;;
	esac

	_min_bytes=$((ZINEROM_MIN_PARTITION_GB * 1024 * 1024 * 1024))
	if [ "$_size" -lt "$_min_bytes" ]; then
		zinerom_refuse "Refused: partition is too small ($(zinerom_gb "$_size")). ZineROM PC needs at least ${ZINEROM_MIN_PARTITION_GB} GB (${ZINEROM_RECOMMENDED_PARTITION_GB} GB recommended)."
		return 1
	fi

	_max_bytes=$((ZINEROM_MAX_PARTITION_GB * 1024 * 1024 * 1024))
	if [ "$_size" -gt "$_max_bytes" ]; then
		ZINEROM_WARN="Note: this partition is larger than ${ZINEROM_MAX_PARTITION_GB} GB. Make sure it is dedicated to ZineROM PC and holds no other data."
	fi
	return 0
}

# zinerom_partition_info <name>   (for example sda3, nvme0n1p5)
# Reads sysfs and blkid into ZINEROM_* variables.
zinerom_partition_info() {
	_name="${1#/dev/}"
	ZINEROM_NAME="$_name"
	ZINEROM_DISK=""
	ZINEROM_PARTNUM=""
	ZINEROM_BYTES=0
	ZINEROM_MODEL=""
	ZINEROM_PTYPE=""
	ZINEROM_FS=""
	ZINEROM_LABEL=""

	_sysdir=""
	for _p in /sys/block/*/"$_name"; do
		if [ -f "$_p/partition" ]; then
			_sysdir="$_p"
			break
		fi
	done
	if [ -n "$_sysdir" ]; then
		ZINEROM_DISK=$(basename "$(dirname "$_sysdir")")
		ZINEROM_PARTNUM=$(cat "$_sysdir/partition" 2>/dev/null)
		_sectors=$(cat "$_sysdir/size" 2>/dev/null)
		case "$_sectors" in
			''|*[!0-9]*) _sectors=0 ;;
		esac
		ZINEROM_BYTES=$((_sectors * 512))
		if [ -r "/sys/block/$ZINEROM_DISK/device/model" ]; then
			ZINEROM_MODEL=$(cat "/sys/block/$ZINEROM_DISK/device/model" 2>/dev/null)
		fi
	fi

	_blkid=$(blkid /dev/"$_name" 2>/dev/null)
	ZINEROM_FS=$(printf '%s' "$_blkid" | sed -n 's/.* TYPE="\([^"]*\)".*/\1/p')
	ZINEROM_LABEL=$(printf '%s' "$_blkid" | sed -n 's/.* LABEL="\([^"]*\)".*/\1/p')

	if [ -n "$ZINEROM_DISK" ] && [ -n "$ZINEROM_PARTNUM" ]; then
		if command -v sgdisk >/dev/null 2>&1; then
			ZINEROM_PTYPE=$(sgdisk -i "$ZINEROM_PARTNUM" /dev/"$ZINEROM_DISK" 2>/dev/null | sed -n 's/^Partition GUID code: \([^ ]*\).*/\1/p' | head -n 1)
		fi
		if [ -z "$ZINEROM_PTYPE" ] && command -v sfdisk >/dev/null 2>&1; then
			ZINEROM_PTYPE=$(sfdisk --part-type /dev/"$ZINEROM_DISK" "$ZINEROM_PARTNUM" 2>/dev/null | tr -d ' ')
		fi
	fi
}

# zinerom_guard_device <name> - inspect a real device and apply the rules.
zinerom_guard_device() {
	zinerom_partition_info "$1"
	if [ -z "$ZINEROM_DISK" ]; then
		zinerom_refuse "Refused: /dev/${1#/dev/} is not a disk partition."
		return 1
	fi
	zinerom_check_values "$ZINEROM_FS" "$ZINEROM_PTYPE" "$ZINEROM_BYTES"
}

# zinerom_target_summary - human readable target description.
zinerom_target_summary() {
	printf 'Partition:  /dev/%s\n' "$ZINEROM_NAME"
	printf 'Disk:       /dev/%s %s\n' "$ZINEROM_DISK" "$ZINEROM_MODEL"
	printf 'Part no.:   %s\n' "$ZINEROM_PARTNUM"
	printf 'Filesystem: %s\n' "${ZINEROM_FS:-empty / unformatted}"
	printf 'Label:      %s\n' "${ZINEROM_LABEL:-none}"
	printf 'Type:       %s\n' "${ZINEROM_PTYPE:-unknown}"
	printf 'Size:       %s\n' "$(zinerom_gb "$ZINEROM_BYTES")"
}

# zinerom_typed_ok <text> - exact typed confirmation.
zinerom_typed_ok() {
	[ "$1" = "INSTALL" ]
}

# zinerom_confirm_typed <device> - dialog input box, requires exact INSTALL.
zinerom_confirm_typed() {
	rm -f /tmp/zinerom_confirm
	dialog --backtitle "$BACK_TITLE" --title " Final confirmation " --cancel-label "Cancel" --inputbox "\n$OS_TITLE will install to /dev/$1 ONLY.\n\n$(zinerom_target_summary)\n\n\Z1ALL DATA ON THIS PARTITION WILL BE LOST.\Zn\nOther partitions and Windows files are NOT touched.\n\nType INSTALL (capital letters) and press Enter to continue:" 22 74 2> /tmp/zinerom_confirm
	if [ $? -ne 0 ]; then
		return 1
	fi
	zinerom_typed_ok "$(cat /tmp/zinerom_confirm 2>/dev/null)"
}
