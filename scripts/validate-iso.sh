#!/usr/bin/env bash
# ZineROM PC Alpha 1 - ISO structural validation (level C).
# Usage: validate-iso.sh <path-to-iso> [workdir]
# This does NOT boot the ISO. It checks files, boot records and patched content.
set -u

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
ISO=${1:-$ROOT/out/ZineROM-PC-Alpha1-x86_64.iso}
TMP=${2:-$(mktemp -d /tmp/zinerom-validate.XXXXXX)}
KEEP_TMP=${KEEP_TMP:-0}
PASS=0
FAIL=0

pass() { PASS=$((PASS + 1)); printf 'PASS: %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL: %s\n' "$1"; }
check() { if eval "$2"; then pass "$1"; else fail "$1"; fi; }

for t in xorriso cpio gzip sha256sum python3; do
	command -v "$t" >/dev/null 2>&1 || { echo "missing tool: $t" >&2; exit 2; }
done

[ -f "$ISO" ] || { echo "FAIL: ISO not found: $ISO" >&2; exit 1; }
ISO=$(cd "$(dirname "$ISO")" && pwd)/$(basename "$ISO")
size=$(stat -c %s "$ISO")
echo "Validating: $ISO ($size bytes)"
check "ISO is larger than 2 GB" "[ $size -gt 2147483648 ]"

if [ -f "$ISO.sha256" ]; then
	check "SHA-256 file matches ISO" "( cd \"\$(dirname \"$ISO\")\" && sha256sum -c \"\$(basename \"$ISO\").sha256\" >/dev/null 2>&1 )"
else
	fail "SHA-256 file exists ($ISO.sha256)"
fi

mkdir -p "$TMP"
# --- boot records
xorriso -indev "$ISO" -report_el_torito plain > "$TMP/eltorito.txt" 2>/dev/null
xorriso -indev "$ISO" -report_system_area plain > "$TMP/sysarea.txt" 2>/dev/null
cat "$TMP/eltorito.txt" "$TMP/sysarea.txt" > "$TMP/bootinfo.txt"
check "El Torito BIOS boot image (isolinux.bin)" "grep -q 'isolinux/isolinux.bin' \"$TMP/bootinfo.txt\""
check "El Torito UEFI boot image (efi.img)" "grep -qiE 'efi.img|UEFI' \"$TMP/bootinfo.txt\""
check "GPT boot partition from isohybrid" "grep -qi 'GPT' \"$TMP/sysarea.txt\""

# --- required files
xorriso -indev "$ISO" -find / -type f 2>/dev/null | tr -d "'" > "$TMP/files.txt"
for f in /kernel /initrd.img /install.img /system.efs /efi/boot/BOOTx64.EFI /efi/boot/android.cfg /isolinux/isolinux.bin /isolinux/isolinux.cfg /boot/grub/efi.img /boot/grub/grub.cfg; do
	check "ISO contains $f" "grep -qx '$f' \"$TMP/files.txt\""
done

# --- extract small files and check ZineROM content
mkdir -p "$TMP/x"
xorriso -osirrox on -indev "$ISO" \
	-extract /efi/boot/android.cfg "$TMP/x/grub-android.cfg" \
	-extract /isolinux/isolinux.cfg "$TMP/x/isolinux.cfg" \
	-extract /.disk/info "$TMP/x/disk-info" \
	-extract /initrd.img "$TMP/x/initrd.img" \
	-extract /install.img "$TMP/x/install.img" \
	-extract /kernel "$TMP/x/kernel" > "$TMP/extract.log" 2>&1

check "selected ISO files extracted" "[ -s \"$TMP/x/grub-android.cfg\" ] && [ -s \"$TMP/x/isolinux.cfg\" ] && [ -s \"$TMP/x/disk-info\" ] && [ -s \"$TMP/x/initrd.img\" ] && [ -s \"$TMP/x/install.img\" ] && [ -s \"$TMP/x/kernel\" ] || { tail -5 \"$TMP/extract.log\"; false; }"
check "GRUB menu has ZineROM PC label" "grep -q 'ZineROM PC Alpha 1' \"$TMP/x/grub-android.cfg\""
check "GRUB menu has Installer entry" "grep -q 'add_entry \"Installer' \"$TMP/x/grub-android.cfg\""
check "GRUB menu has no AUTO_INSTALL" "! grep -q 'AUTO_INSTALL' \"$TMP/x/grub-android.cfg\""
check "GRUB menu keeps Windows/UEFI chainload" "grep -q 'add_os_if_exists' \"$TMP/x/grub-android.cfg\""
check "isolinux menu has ZineROM PC label" "grep -q 'ZineROM PC' \"$TMP/x/isolinux.cfg\""
check "isolinux menu has Installer entry" "grep -q 'INSTALL=1' \"$TMP/x/isolinux.cfg\""
check "isolinux menu has no AUTO_INSTALL" "! grep -q 'AUTO_INSTALL' \"$TMP/x/isolinux.cfg\""
check ".disk/info names ZineROM" "grep -q 'ZineROM PC' \"$TMP/x/disk-info\""
check "kernel is an x86 bzImage (HdrS magic at 0x202)" "[ \"\$(dd if=\"$TMP/x/kernel\" bs=1 skip=514 count=4 2>/dev/null)\" = \"HdrS\" ]"

# --- initrd
mkdir -p "$TMP/initrd"
( cd "$TMP/initrd" && gzip -dc "$TMP/x/initrd.img" | cpio -iud --quiet ) 2>/dev/null
check "initrd unpacks" "[ -f \"$TMP/initrd/init\" ]"
check "initrd scripts/00-ver names ZineROM PC" "grep -q 'OS_TITLE=\"ZineROM PC\"' \"$TMP/initrd/scripts/00-ver\""
check "initrd 00-ver sets VER=alpha1" "grep -q 'VER=alpha1' \"$TMP/initrd/scripts/00-ver\""

# --- installer
mkdir -p "$TMP/inst"
( cd "$TMP/inst" && gzip -dc "$TMP/x/install.img" | cpio -iud --quiet ) 2>/dev/null
check "install.img contains scripts/1-install" "[ -f \"$TMP/inst/scripts/1-install\" ]"
check "install.img contains zinerom-lib.sh" "[ -f \"$TMP/inst/scripts/zinerom-lib.sh\" ]"
check "patched installer passes sh -n" "sh -n \"$TMP/inst/scripts/1-install\""
check "patcher output marker present" "grep -q 'ZineROM PC Alpha 1 branding' \"$TMP/inst/scripts/1-install\""
check "installer refuses AUTO_INSTALL" "grep -q 'AUTO_INSTALL is disabled' \"$TMP/inst/scripts/1-install\""
check "installer requires typed INSTALL" "grep -q 'zinerom_confirm_typed' \"$TMP/inst/scripts/1-install\""
check "installer format/fs menus have no ntfs/fat32/exfat/f2fs" "! awk '/^(format_fs|make_userdata_part|make_esp)\\(\\)/{f=1} f{print} f&&/^\\}/{f=0}' \"$TMP/inst/scripts/1-install\" | grep -qE 'ntfs|fat32|exfat|f2fs'"
check "patched installer guards userdata partition" "grep -q 'make_userdata_part' \"$TMP/inst/scripts/1-install\" && grep -q 'zinerom_guard_device' \"$TMP/inst/scripts/1-install\""
check "installer never formats the ESP" "grep -q 'The ESP is NOT formatted' \"$TMP/inst/scripts/1-install\" && ! grep -q 'fat32 (CAREFUL)' \"$TMP/inst/scripts/1-install\""
check "installed GRUB template has no Auto Install" "! grep -q 'Auto Install' \"$TMP/inst/grub2/efi/boot/android.cfg\""
check "installer UEFI label is ZineROM-PC" "grep -q 'EFI_LABEL=\"ZineROM-PC\"' \"$TMP/inst/scripts/1-install\""

echo
echo "Validation result: $PASS passed, $FAIL failed"
if [ "$KEEP_TMP" != "1" ]; then rm -rf "$TMP"; fi
[ "$FAIL" -eq 0 ] || exit 1
exit 0
