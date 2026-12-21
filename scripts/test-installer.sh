#!/usr/bin/env bash
# ZineROM PC Alpha 1 - installer safety tests (fixtures, no root needed).
# Usage: test-installer.sh
# Optional: PATCHED_INSTALL_DIR=/path/to/extracted/patched/install.img/tree
set -u

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
LIB="$ROOT/overlay/installer/zinerom-lib.sh"
PASS=0
FAIL=0
GB=1073741824

pass() { PASS=$((PASS + 1)); printf 'PASS: %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL: %s\n' "$1"; }

# shellcheck source=/dev/null
. "$LIB"

expect_refuse() {
	desc=$1; shift
	if zinerom_check_values "$@" >/dev/null 2>&1; then
		fail "$desc (was accepted)"
	else
		pass "$desc [$(zinerom_last_refusal | cut -c1-60)...]"
	fi
}

expect_accept() {
	desc=$1; shift
	if zinerom_check_values "$@" >/dev/null 2>&1; then
		pass "$desc"
	else
		fail "$desc ($(zinerom_last_refusal))"
	fi
}

LINUX_GPT=0fc63daf-8483-4772-8e79-3d69d8477de4
ESP_GPT=C12A7328-F81F-11D2-BA4B-00A0C93EC93B
MS_BASIC_GPT=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7
WIN_RECOVERY_GPT=DE94BBA4-06D1-4D40-A16A-BFD50179D6AC

echo "== zinerom_check_values fixtures =="
expect_refuse "NTFS on Linux-typed 85 GB partition is refused" ntfs "$LINUX_GPT" $((85 * GB))
expect_refuse "NTFS on Microsoft basic data 250 GB is refused" ntfs "$MS_BASIC_GPT" $((250 * GB))
expect_refuse "vfat (FAT32) is refused" vfat "$LINUX_GPT" $((85 * GB))
expect_refuse "exfat is refused" exfat "$LINUX_GPT" $((85 * GB))
expect_refuse "BitLocker is refused" BitLocker "$MS_BASIC_GPT" $((250 * GB))
expect_refuse "LUKS is refused" crypto_LUKS "$LINUX_GPT" $((85 * GB))
expect_refuse "swap is refused" swap "$LINUX_GPT" $((8 * GB))
expect_refuse "ESP GUID is refused" ext4 "$ESP_GPT" $((85 * GB))
expect_refuse "ESP MBR type ef is refused" "" ef $((85 * GB))
expect_refuse "EF00 type is refused" "" EF00 $((85 * GB))
expect_refuse "MBR type 07 (NTFS) with empty fs is refused" "" 07 $((250 * GB))
expect_refuse "Windows recovery GPT type is refused" "" "$WIN_RECOVERY_GPT" $((85 * GB))
expect_refuse "ext4 20 GB is too small" ext4 "$LINUX_GPT" $((20 * GB))
expect_refuse "ext4 31 GB is too small" ext4 "$LINUX_GPT" $((31 * GB))
expect_refuse "missing size is refused" ext4 "$LINUX_GPT" ""
expect_refuse "non-numeric size is refused" ext4 "$LINUX_GPT" "abc"

expect_accept "ext4 85 GB on Linux GPT partition is accepted" ext4 "$LINUX_GPT" $((85 * GB))
expect_accept "ext4 exactly 32 GB is accepted" ext4 "$LINUX_GPT" $((32 * GB))
expect_accept "empty (unformatted) 80 GB on Linux GPT is accepted" "" "$LINUX_GPT" $((80 * GB))
expect_accept "ext4 80 GB on MBR type 83 is accepted" ext4 83 $((80 * GB))
expect_accept "ext4 85 GB on ext3 is accepted" ext3 "$LINUX_GPT" $((85 * GB))

zinerom_check_values ext4 "$LINUX_GPT" $((85 * GB)) >/dev/null 2>&1
[ -z "$ZINEROM_WARN" ] && pass "85 GB gives no size warning" || fail "85 GB gives no size warning ($ZINEROM_WARN)"
zinerom_check_values ext4 "$LINUX_GPT" $((200 * GB)) >/dev/null 2>&1
[ -n "$ZINEROM_WARN" ] && pass "200 GB gives a size warning" || fail "200 GB gives a size warning"

echo "== typed confirmation =="
zinerom_typed_ok "INSTALL" && pass "INSTALL is accepted" || fail "INSTALL is accepted"
for bad in "install" "Install" "Yes" "yes" "y" "" " INSTALL" "INSTALL " "INSTALL!"; do
	if zinerom_typed_ok "$bad"; then fail "typed text '$bad' is refused"; else pass "typed text '$bad' is refused"; fi
done

echo "== static checks on overlay =="
GRUB="$ROOT/overlay/efi/boot/android.cfg"
ISO_CFG="$ROOT/overlay/isolinux/isolinux.cfg"
grep -q 'AUTO_INSTALL' "$GRUB" && fail "GRUB overlay has no AUTO_INSTALL" || pass "GRUB overlay has no AUTO_INSTALL"
grep -q 'AUTO_INSTALL' "$ISO_CFG" && fail "isolinux overlay has no AUTO_INSTALL" || pass "isolinux overlay has no AUTO_INSTALL"
grep -q 'Auto Install' "$GRUB" && fail "GRUB overlay has no Auto Install entry" || pass "GRUB overlay has no Auto Install entry"
grep -q 'ZineROM PC' "$GRUB" && pass "GRUB overlay has ZineROM labels" || fail "GRUB overlay has ZineROM labels"
grep -q 'ZineROM PC' "$ISO_CFG" && pass "isolinux overlay has ZineROM labels" || fail "isolinux overlay has ZineROM labels"
bash -n "$ROOT/scripts/build-iso.sh" && pass "build-iso.sh passes bash -n" || fail "build-iso.sh passes bash -n"
bash -n "$ROOT/scripts/validate-iso.sh" && pass "validate-iso.sh passes bash -n" || fail "validate-iso.sh passes bash -n"

if [ -n "${PATCHED_INSTALL_DIR:-}" ]; then
	echo "== checks on patched installer tree: $PATCHED_INSTALL_DIR =="
	INST="$PATCHED_INSTALL_DIR"
	if [ -f "$INST/scripts/1-install" ]; then
		sh -n "$INST/scripts/1-install" && pass "patched 1-install passes sh -n" || fail "patched 1-install passes sh -n"
		sh -n "$INST/scripts/zinerom-lib.sh" && pass "zinerom-lib.sh passes sh -n" || fail "zinerom-lib.sh passes sh -n"
		grep -q 'crash' /dev/null 2>/dev/null || true
		check_grep() { if grep -q "$2" "$3"; then pass "$1"; else fail "$1"; fi; }
		check_not_grep() { if grep -q "$2" "$3"; then fail "$1"; else pass "$1"; fi; }
		check_grep "patched installer sources zinerom-lib.sh" 'zinerom-lib.sh' "$INST/scripts/1-install"
		check_grep "patched installer refuses AUTO_INSTALL" 'AUTO_INSTALL is disabled' "$INST/scripts/1-install"
		check_grep "patched installer auto_partition is disabled" 'automatic partitioning are disabled' "$INST/scripts/1-install"
		check_grep "patched installer uses typed confirmation" 'zinerom_confirm_typed' "$INST/scripts/1-install"
		check_grep "patched installer calls guard in format_fs" 'zinerom_guard_device' "$INST/scripts/1-install"
		if awk '/^(format_fs|make_userdata_part|make_esp)\(\)/{f=1} f{print} f&&/^\}/{f=0}' "$INST/scripts/1-install" | grep -qE 'ntfs|fat32|exfat|f2fs'; then fail "format/fs menus have no ntfs/fat32/exfat/f2fs"; else pass "format/fs menus have no ntfs/fat32/exfat/f2fs"; fi
		check_grep "userdata partition is guarded" 'zinerom_guard_device "$dev"' "$INST/scripts/1-install"
		check_grep "ESP is never formatted" 'The ESP is NOT formatted' "$INST/scripts/1-install"
		check_grep "UEFI label is ZineROM-PC" 'EFI_LABEL="ZineROM-PC"' "$INST/scripts/1-install"
		check_not_grep "installed GRUB template has no Auto Install" 'Auto Install' "$INST/grub2/efi/boot/android.cfg"
		check_grep "installed GRUB template keeps Windows BIOS placeholder" '#WINDOWS_BIOS_ENTRY' "$INST/grub2/efi/boot/android.cfg"
	else
		fail "PATCHED_INSTALL_DIR does not contain scripts/1-install"
	fi
else
	echo "SKIP: PATCHED_INSTALL_DIR not set; patched installer tree checks not run."
fi

echo
echo "Installer tests: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
