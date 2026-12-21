#!/usr/bin/env bash
# ZineROM PC Alpha 1 - ISO build script (remaster of the verified upstream ISO)
# License: GPL-2.0-only
#
# Steps:
#   1. Download the upstream Bliss OS 16.9.7 FOSS ISO and verify SHA-256.
#   2. Extract it with xorriso.
#   3. Apply the ZineROM overlay: boot menus, branding, initrd, patched installer.
#   4. Optionally inject the ZineROM Home APK into system.img/system.efs (WITH_UI=1).
#   5. Rebuild a hybrid BIOS+UEFI ISO with xorriso and write a SHA-256 file.
#
# Environment:
#   WORK   work directory (default: <repo>/work)
#   CACHE  upstream ISO cache (default: <repo>/dl)
#   OUT    output directory (default: <repo>/out)
#   WITH_UI=1      inject out/ZineROMHome.apk (or UI_APK) into system.efs
#   KEEP_WORK=0    remove big temporary files after the build (default: 1)
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=/dev/null
source "$ROOT/config/base.env"

WORK=${WORK:-$ROOT/work}
CACHE=${CACHE:-$ROOT/dl}
OUT=${OUT:-$ROOT/out}
ISO_NAME=${ISO_NAME:-ZineROM-PC-Alpha1-x86_64.iso}
ISO_OUT=${ISO_OUT:-$OUT/$ISO_NAME}
KEEP_WORK=${KEEP_WORK:-1}

log() { printf '[build-iso] %s\n' "$*" >&2; }
die() { printf '[build-iso] ERROR: %s\n' "$*" >&2; exit 1; }

# Extract a gzip cpio archive. The upstream install.img archive ends without a
# clean cpio trailer, so cpio returns 2 with "premature end of file" after all
# members are written. Accept that case and verify the result afterwards.
extract_cpio_gz() {
	local archive=$1 dest=$2 logf=$3 rc
	mkdir -p "$dest"
	set +e
	( cd "$dest" && gzip -dc "$archive" | cpio -iud ) >"$logf" 2>&1
	rc=$?
	set -e
	if [ "$rc" -ne 0 ]; then
		if grep -v -e 'premature end of file' -e 'blocks' -e '^$' "$logf" | grep -q .; then
			tail -5 "$logf" >&2
			die "cpio extraction of $archive failed (rc=$rc)"
		fi
		log "note: $archive has no clean cpio trailer (upstream); continuing"
	fi
}

for t in xorriso cpio gzip python3 sha256sum curl stat; do
	command -v "$t" >/dev/null 2>&1 || die "missing required tool: $t"
done

mkdir -p "$WORK" "$CACHE" "$OUT"
ISO_CACHE="$CACHE/$BASE_ISO_FILENAME"

# ---------------------------------------------------------------- 1. upstream
if [ ! -f "$ISO_CACHE" ]; then
	log "Downloading $BASE_NAME ..."
	curl -fL --retry 3 --retry-delay 5 -o "$ISO_CACHE.part" "$BASE_ISO_URL"
	mv "$ISO_CACHE.part" "$ISO_CACHE"
fi

log "Verifying upstream SHA-256 ..."
if ! printf '%s  %s\n' "$BASE_ISO_SHA256" "$ISO_CACHE" | sha256sum -c - >/dev/null 2>&1; then
	die "upstream ISO SHA-256 mismatch; refusing to build from an unverified base"
fi
actual_size=$(stat -c %s "$ISO_CACHE")
[ "$actual_size" = "$BASE_ISO_SIZE_BYTES" ] || die "upstream size $actual_size != expected $BASE_ISO_SIZE_BYTES"
log "Upstream verified: $BASE_ISO_FILENAME ($actual_size bytes, SHA-256 OK)"

# ---------------------------------------------------------------- 2. extract
log "Extracting upstream ISO ..."
rm -rf "$WORK/iso" "$WORK/initrd" "$WORK/install" "$WORK/sysx"
mkdir -p "$WORK/iso"
xorriso -osirrox on -indev "$ISO_CACHE" -extract / "$WORK/iso" >"$WORK/extract.log" 2>&1
chmod -R u+w "$WORK/iso"
for f in kernel initrd.img install.img system.efs efi/boot/BOOTx64.EFI efi/boot/android.cfg isolinux/isolinux.bin boot/grub/efi.img; do
	[ -e "$WORK/iso/$f" ] || die "upstream ISO is missing expected file: $f"
done

# ---------------------------------------------------------------- 3. overlay
log "Applying ZineROM boot overlay ..."
cp "$ROOT/overlay/efi/boot/android.cfg" "$WORK/iso/efi/boot/android.cfg"
cp "$ROOT/overlay/isolinux/isolinux.cfg" "$WORK/iso/isolinux/isolinux.cfg"
printf 'ZineROM PC Alpha 1 (Android-x86 base)\n' > "$WORK/iso/.disk/info"

# ---------------------------------------------------------------- 4. initrd
log "Patching initrd branding ..."
extract_cpio_gz "$WORK/iso/initrd.img" "$WORK/initrd" "$WORK/cpio-initrd.log"
[ -f "$WORK/initrd/init" ] || die "initrd did not contain /init"
[ -f "$WORK/initrd/scripts/00-ver" ] || die "initrd has no scripts/00-ver"
cat > "$WORK/initrd/scripts/00-ver" <<'EOF'
VER=alpha1
OS_TITLE="ZineROM PC"
EOF
( cd "$WORK/initrd" && find . -print0 | LC_ALL=C sort -z | cpio --null -o -H newc --owner=0:0 --quiet | gzip -9 > "$WORK/iso/initrd.img" )

# ---------------------------------------------------------------- 5. installer
log "Patching installer (install.img) ..."
extract_cpio_gz "$WORK/iso/install.img" "$WORK/install" "$WORK/cpio-install.log"
[ -f "$WORK/install/scripts/1-install" ] || die "install.img did not contain scripts/1-install"
python3 "$ROOT/scripts/patch-installer.py" "$WORK/install" "$ROOT/overlay/installer"
sh -n "$WORK/install/scripts/1-install" || die "patched installer has a shell syntax error"
( cd "$WORK/install" && find . -print0 | LC_ALL=C sort -z | cpio --null -o -H newc --owner=0:0 --quiet | gzip -9 > "$WORK/iso/install.img" )

# ---------------------------------------------------------------- 6. system.efs
if [ "${WITH_UI:-0}" = "1" ]; then
	APK=${UI_APK:-$OUT/ZineROMHome.apk}
	[ -f "$APK" ] || die "WITH_UI=1 but no APK at $APK (run scripts/build-ui-apk.sh first)"
	for t in fsck.erofs mkfs.erofs debugfs e2fsck; do command -v "$t" >/dev/null 2>&1 || die "WITH_UI=1 needs $t"; done
	log "Injecting $(basename "$APK") into system.efs (extracting system.efs, this needs ~5 GB free) ..."
	rm -rf "$WORK/sysx"; mkdir -p "$WORK/sysx"
	fsck.erofs --extract="$WORK/sysx" "$WORK/iso/system.efs" >"$WORK/fsck-erofs.log" 2>&1
	[ -f "$WORK/sysx/system.img" ] || die "system.efs did not contain system.img"
	if ! debugfs -R "stat /system/app" "$WORK/sysx/system.img" >/dev/null 2>&1; then
		die "system.img has no /system/app directory; cannot inject the APK"
	fi
	debugfs -w -R "mkdir /system/app/ZineROMHome" "$WORK/sysx/system.img" >/dev/null 2>&1 || true
	debugfs -w -R "write $APK /system/app/ZineROMHome/ZineROMHome.apk" "$WORK/sysx/system.img" >"$WORK/debugfs-write.log" 2>&1
	debugfs -R "stat /system/app/ZineROMHome/ZineROMHome.apk" "$WORK/sysx/system.img" 2>/dev/null | grep -q 'Inode:' || die "APK write into system.img failed"
	e2fsck -fy "$WORK/sysx/system.img" >"$WORK/e2fsck.log" 2>&1 || true
	e2fsck -fn "$WORK/sysx/system.img" >/dev/null 2>&1 || die "system.img is not clean after APK injection"
	log "Recompressing system.efs with lz4hc ..."
	rm -f "$WORK/iso/system.efs"
	mkfs.erofs -zlz4hc "$WORK/iso/system.efs" "$WORK/sysx" >"$WORK/mkfs-erofs.log" 2>&1
	rm -rf "$WORK/sysx"
	log "system.efs rebuilt with ZineROMHome.apk"
else
	log "WITH_UI is not 1: upstream system.efs is reused unchanged."
fi

# ---------------------------------------------------------------- 7. ISO
ISOHDPFX=${ISOHDPFX:-}
if [ -z "$ISOHDPFX" ]; then
	for p in /usr/lib/ISOLINUX/isohdpfx.bin /usr/lib/syslinux/mbr/isohdpfx.bin /usr/share/syslinux/isohdpfx.bin /usr/share/syslinux/mbr/isohdpfx.bin; do
		[ -f "$p" ] && ISOHDPFX="$p" && break
	done
fi
[ -n "$ISOHDPFX" ] || die "isohdpfx.bin not found (install the isolinux/syslinux package or set ISOHDPFX)"

MKSIG=""
case "${ZINEROM_UNSIGNED:-0}" in
1) MKSIG=1 ;;
esac

log "Building hybrid ISO (BIOS isolinux + UEFI GRUB2 El Torito + GPT) ..."
rm -f "$ISO_OUT" "$ISO_OUT.sha256"
XORRISO_ARGS=(
	-as mkisofs
	-r -J -joliet-long
	-V "ZineROM-PC-Alpha1"
	-A "ZineROM PC Alpha 1"
	-p "ZineROM PC build"
	--mbr-force-bootable
	-isohybrid-mbr "$ISOHDPFX"
	-b isolinux/isolinux.bin
	-c isolinux/boot.cat
	-no-emul-boot
	-boot-load-size 4
	-boot-info-table
	-eltorito-alt-boot
	-e boot/grub/efi.img
	-no-emul-boot
	-isohybrid-gpt-basdat
	-o "$ISO_OUT"
	"$WORK/iso"
)
if [ -n "$MKSIG" ]; then
	XORRISO_ARGS+=(--modification-date="2026122100000000")
fi
xorriso "${XORRISO_ARGS[@]}" >"$WORK/mkisofs.log" 2>&1 || { tail -20 "$WORK/mkisofs.log" >&2; die "xorriso failed"; }

[ -s "$ISO_OUT" ] || die "ISO was not produced"
( cd "$OUT" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256" )
iso_size=$(stat -c %s "$ISO_OUT")
log "ISO built: $ISO_OUT ($iso_size bytes)"
log "SHA-256: $(cat "$ISO_OUT.sha256")"

if [ "$KEEP_WORK" = "0" ]; then
	rm -rf "$WORK/iso" "$WORK/initrd" "$WORK/install"
fi
