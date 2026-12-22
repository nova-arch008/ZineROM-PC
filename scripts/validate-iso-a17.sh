#!/usr/bin/env bash
# Structural validation of the ZineROM PC Alpha 2 (Android 17) ISO (level C).
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=/dev/null
source "$ROOT/config/base-a17.env"

ISO="${1:-$ROOT/out/ZineROM-PC-Alpha2-A17-x86_64.iso}"
XORRISO="${XORRISO:-xorriso}"
PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/zr-a17-val.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

ok() { PASS=$((PASS + 1)); printf '  PASS  %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$1"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

[ -f "$ISO" ] || { echo "ISO not found: $ISO" >&2; exit 2; }
echo "ZineROM PC Alpha 2 validation: $ISO"

# --- file level -------------------------------------------------------------
isize="$(stat -c %s "$ISO")"
check "ISO size > 2 GiB ($isize bytes)" '[ "$isize" -gt 2147483648 ]'
check "SHA-256 file exists" '[ -f "$ISO.sha256" ]'
check "SHA-256 matches" '(cd "$(dirname "$ISO")" && sha256sum -c "$(basename "$ISO").sha256" >/dev/null 2>&1)'

"$XORRISO" -indev "$ISO" -report_el_torito plain -report_system_area plain >"$TMP/layout.txt" 2>&1
check "El Torito BIOS boot image (eltorito.img)" 'grep -q "El Torito boot img :   1  BIOS" "$TMP/layout.txt" && grep -q "eltorito.img" "$TMP/layout.txt"'
check "El Torito UEFI boot image (efi.img)" 'grep -q "UEFI" "$TMP/layout.txt" && grep -q "/efi.img" "$TMP/layout.txt"'
check "isohybrid protective MBR + GPT" 'grep -q "protective-msdos-label" "$TMP/layout.txt" && grep -q "GPT" "$TMP/layout.txt"'
check "volume id is LINEAGE_PC (kept for shim/pc-init)" 'grep -q "LINEAGE_PC" "$TMP/layout.txt"'

"$XORRISO" -indev "$ISO" -find / >"$TMP/tree.txt" 2>/dev/null
for f in /boot/grub/grub.cfg /boot/grub/loopback.cfg /boot/grub/i386-pc/eltorito.img \
         /efi.img /EFI/BOOT/BOOTX64.EFI /lineage/kernel /lineage/initrd.img \
         /lineage/system.img /lineage/install-live.id /lineage/grubx64.efi \
         /lineage/shimx64.efi /lineage/mmx64.efi \
         /lineage/ENROLL_THIS_KEY_IN_MOKMANAGER.der /ZINEROM_README.TXT; do
  check "exists $f" "grep -qx \"'$f'\" \"\$TMP/tree.txt\""
done

# --- extract the small files ------------------------------------------------
extract() { "$XORRISO" -indev "$ISO" -osirrox on -extract "$1" "$2" >/dev/null 2>&1 || true; }
for pair in /boot/grub/grub.cfg:grub.cfg /boot/grub/loopback.cfg:loopback.cfg \
            /lineage/install-live.id:live.id /ZINEROM_README.TXT:readme.txt \
            /lineage/SECURE_BOOT.txt:sb.txt /lineage/kernel:kernel /lineage/initrd.img:initrd.img; do
  extract "/${pair%%:*}" "$TMP/${pair##*:}"
done

G="$TMP/grub.cfg"
check "menu: default Live entry" 'grep -q "menuentry \"ZineROM PC Alpha 2 Live (Android 17)\"" "$G"'
check "menu: Installer entry" 'grep -q "ZineROM PC Installer" "$G"'
check "menu: safe graphics entry" 'grep -q "safe graphics (nomodeset)" "$G"'
check "menu: persistent live entry" 'grep -q "pc.persist=1" "$G"'
check "menu: Diagnostics submenu" 'grep -q "submenu \"ZineROM PC Diagnostics" "$G"'
check "menu: serial debug entry" 'grep -q "console=ttyS0,115200" "$G"'
check "menu: UEFI firmware settings entry" 'grep -q "fwsetup" "$G"'
check "menu: Windows chainload entry" 'grep -q "chainloader /EFI/Microsoft/Boot/bootmgfw.efi" "$G"'
check "menu: no Auto Install entry" '! grep -qi "auto.install\|AUTO_INSTALL" "$G"'
check "menu: no upstream LineageOS title left as entry" '! grep -q "menuentry \"LineageOS" "$G"'
check "menu: every linux line uses pc.src=lineage pc.live=1 pc.id=live" \
  '! grep "linux /lineage/kernel" "$G" | grep -v "pc.src=lineage pc.live=1 pc.id=live" | grep -q .'
check "loopback.cfg: every linux line has iso-scan/filename" \
  'grep "linux /lineage/kernel" "$TMP/loopback.cfg" | grep -v "iso-scan/filename=\${iso_path}" > "$TMP/lb-bad"; [ ! -s "$TMP/lb-bad" ]'
check "live id file is 'live'" '[ "$(tr -d "\r\n" < "$TMP/live.id")" = "live" ]'
check "readme names Android 17" 'grep -q "Android 17" "$TMP/readme.txt"'
check "Secure Boot note is ZineROM branded" 'grep -q "ZineROM PC Alpha 2" "$TMP/sb.txt"'

# --- kernel / initrd --------------------------------------------------------
check "kernel size matches upstream (20170320)" '[ "$(stat -c %s "$TMP/kernel")" = "20170320" ]'
check "kernel has x86 bzImage magic HdrS" '[ "$(dd if="$TMP/kernel" bs=1 skip=514 count=4 2>/dev/null)" = "HdrS" ]'
check "initrd size matches upstream (21541433)" '[ "$(stat -c %s "$TMP/initrd.img")" = "21541433" ]'
check "initrd carries pc-init (in the gzip'd cpio after the microcode cpio)" 'python3 - "$TMP/initrd.img" <<"PY"
import gzip, sys
d = open(sys.argv[1], "rb").read()
i = d.find(b"\x1f\x8b\x08")
assert i > 0, "no gzip member"
sys.exit(0 if b"pc-init" in gzip.decompress(d[i:]) else 1)
PY'

# --- system image (EROFS) ---------------------------------------------------
"$XORRISO" -indev "$ISO" -osirrox on -extract /lineage/system.img "$TMP/system.img" >/dev/null 2>&1 || true
check "system.img extracted" '[ -s "$TMP/system.img" ]'
check "system.img size matches upstream (2809098240)" '[ "$(stat -c %s "$TMP/system.img")" = "2809098240" ]'
check "system.img is EROFS (magic e2e1f5e0)" '[ "$(dd if="$TMP/system.img" bs=1 skip=1024 count=4 2>/dev/null | od -An -tx1 | tr -d " \n")" = "e2e1f5e0" ]'

if [ -n "${SYS_ROOT:-}" ] && [ -f "$SYS_ROOT/system/build.prop" ]; then
  check "system build.prop says Android 17 (release)" 'grep -qx "ro.build.version.release=17" "$SYS_ROOT/system/build.prop"'
  check "system build.prop says SDK 37" 'grep -qx "ro.build.version.sdk=37" "$SYS_ROOT/system/build.prop"'
fi

echo
echo "Result: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
