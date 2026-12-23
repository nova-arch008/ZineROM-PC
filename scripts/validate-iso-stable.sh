#!/usr/bin/env bash
# Structural validation of the ZineROM PC Ultra Stable Edition (Android 17) ISO.
# Levels B/C: ISO structure, boot menu, kernel/initrd, system image, EROFS check.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=/dev/null
source "$ROOT/config/base-stable.env"

ISO="${1:-$ROOT/out/ZineROM-PC-UltraStable-x86_64.iso}"
XORRISO="${XORRISO:-xorriso}"
FSCK_EROFS="${FSCK_EROFS:-fsck.erofs}"
PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/zr-stable-val.XXXXXX")"
trap 'chmod -R u+w "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT

ok() { PASS=$((PASS + 1)); printf '  PASS  %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$1"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

[ -f "$ISO" ] || { echo "ISO not found: $ISO" >&2; exit 2; }
echo "ZineROM PC Ultra Stable validation: $ISO"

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

# --- extract the small files and system image ------------------------------
extract() { "$XORRISO" -indev "$ISO" -osirrox on -extract "$1" "$2" >/dev/null 2>&1 || true; }
for pair in /boot/grub/grub.cfg:grub.cfg /boot/grub/loopback.cfg:loopback.cfg \
            /lineage/install-live.id:live.id /ZINEROM_README.TXT:readme.txt \
            /lineage/SECURE_BOOT.txt:sb.txt /lineage/kernel:kernel /lineage/initrd.img:initrd.img; do
  extract "/${pair%%:*}" "$TMP/${pair##*:}"
done

G="$TMP/grub.cfg"
check "menu: default Ultra Stable Live entry" 'grep -q "menuentry \"ZineROM PC Ultra Stable Live (Android 17)\"" "$G"'
check "menu: Installer entry" 'grep -q "ZineROM PC Ultra Stable Installer" "$G"'
check "menu: persistent live entry" 'grep -q "pc.persist=1" "$G"'
check "menu: Intel UHD 620 only fallback (amdgpu.modeset=0)" 'grep -q "Intel UHD 620 only (Radeon off: amdgpu.modeset=0)" "$G"'
check "menu: safe graphics (nomodeset)" 'grep -q "safe graphics (nomodeset)" "$G"'
check "menu: Diagnostics submenu" 'grep -q "submenu \"ZineROM PC Ultra Stable Diagnostics" "$G"'
check "menu: Recovery and rescue submenu" 'grep -q "submenu \"ZineROM PC Ultra Stable Recovery and rescue\"" "$G"'
check "menu: Help submenu" 'grep -q "submenu \"ZineROM PC Ultra Stable Help\"" "$G"'
check "menu: chainload installed system (grubx64.efi)" 'grep -q "chainloader /EFI/LineageOS/grubx64.efi" "$G"'
check "menu: chainload installed shim (shimx64.efi)" 'grep -q "chainloader /EFI/LineageOS/shimx64.efi" "$G"'
check "menu: Windows chainload entry" 'grep -q "chainloader /EFI/Microsoft/Boot/bootmgfw.efi" "$G"'
check "menu: UEFI firmware settings entry" 'grep -q "fwsetup" "$G"'
check "menu: serial debug entry" 'grep -q "console=ttyS0,115200" "$G"'
check "menu: ADB over network entry" 'grep -q "androidboot.pc.adb=1" "$G"'
check "menu: live without KernelSU entry" 'grep -q "pc.ksu=0" "$G"'
check "menu: no Auto Install entry" '! grep -qi "auto.install\\|AUTO_INSTALL" "$G"'
check "menu: no upstream LineageOS menuentry title" '! grep -q "menuentry \"LineageOS" "$G"'
check "menu: every linux line uses pc.src=lineage pc.live=1 pc.id=live" \
  '! grep "linux /lineage/kernel" "$G" | grep -v "pc.src=lineage pc.live=1 pc.id=live" | grep -q .'
check "menu: default entry keeps exact upstream command line" \
  'grep -A1 "menuentry \"ZineROM PC Ultra Stable Live (Android 17)\"" "$G" | grep -q "androidboot.hardware=pc androidboot.selinux=permissive firmware_class.path=/vendor/firmware console=tty0 loglevel=4 printk.devkmsg=on pc.src=lineage pc.live=1 pc.id=live quiet"'
check "loopback.cfg: every linux line has iso-scan/filename" \
  'grep "linux /lineage/kernel" "$TMP/loopback.cfg" | grep -v "iso-scan/filename=" > "$TMP/lb-bad"; [ ! -s "$TMP/lb-bad" ]'
if grep -Fq 'iso-scan/filename=${iso_path}' "$TMP/loopback.cfg"; then
  ok "loopback.cfg: uses iso-scan/filename=\${iso_path}"
else
  bad "loopback.cfg: uses iso-scan/filename=\${iso_path}"
fi
check "live id file is 'live'" '[ "$(tr -d "\r\n" < "$TMP/live.id")" = "live" ]'
check "readme names Ultra Stable Edition" 'grep -q "ZineROM PC - Ultra Stable Edition" "$TMP/readme.txt"'
check "readme names Android 17" 'grep -q "Android 17" "$TMP/readme.txt"'
check "readme names 90 GB target partition" 'grep -q "90 GB" "$TMP/readme.txt"'
check "Secure Boot note is Ultra Stable branded" 'grep -q "ZineROM PC Ultra Stable Edition" "$TMP/sb.txt"'

# --- kernel / initrd --------------------------------------------------------
check "kernel size matches pinned upstream ($BASE_KERNEL_SIZE)" '[ "$(stat -c %s "$TMP/kernel")" = "$BASE_KERNEL_SIZE" ]'
check "kernel has x86 bzImage magic HdrS" '[ "$(dd if="$TMP/kernel" bs=1 skip=514 count=4 2>/dev/null)" = "HdrS" ]'
check "initrd size matches pinned upstream ($BASE_INITRD_SIZE)" '[ "$(stat -c %s "$TMP/initrd.img")" = "$BASE_INITRD_SIZE" ]'
check "initrd carries pc-init (in the gzip'd cpio after the microcode cpio)" 'python3 - "$TMP/initrd.img" <<"PY"
import gzip, sys
d = open(sys.argv[1], "rb").read()
i = d.find(b"\x1f\x8b\x08")
assert i > 0, "no gzip member"
sys.exit(0 if b"pc-init" in gzip.decompress(d[i:]) else 1)
PY'

# --- system image (EROFS) ---------------------------------------------------
extract /lineage/system.img "$TMP/system.img"
check "system.img extracted" '[ -s "$TMP/system.img" ]'
check "system.img size matches pinned upstream ($BASE_SYSTEM_SIZE)" '[ "$(stat -c %s "$TMP/system.img")" = "$BASE_SYSTEM_SIZE" ]'
check "system.img is EROFS (magic e2e1f5e0)" '[ "$(dd if="$TMP/system.img" bs=1 skip=1024 count=4 2>/dev/null | od -An -tx1 | tr -d " \n")" = "e2e1f5e0" ]'
if command -v "$FSCK_EROFS" >/dev/null 2>&1; then
  if "$FSCK_EROFS" "$TMP/system.img" >/dev/null 2>&1; then
    ok "system.img passes fsck.erofs integrity check"
  else
    bad "system.img passes fsck.erofs integrity check"
  fi
else
  echo "  NOTE  fsck.erofs not found: filesystem integrity check skipped"
fi

if [ -n "${SYS_ROOT:-}" ] && [ -f "$SYS_ROOT/system/build.prop" ]; then
  BP="$SYS_ROOT/system/build.prop"
  check "system build.prop says Android 17 (release)" 'grep -qx "ro.build.version.release=17" "$BP"'
  check "system build.prop says SDK 37" 'grep -qx "ro.build.version.sdk=37" "$BP"'
  check "system build.prop says security patch $BASE_SECURITY_PATCH" "grep -qx \"ro.build.version.security_patch=$BASE_SECURITY_PATCH\" \"\$BP\""
  check "system build.prop matches pinned fingerprint" "grep -qx \"ro.build.fingerprint=$BASE_BUILD_FINGERPRINT\" \"\$BP\""
  check "PcInstaller APK present" '[ -f "$SYS_ROOT/system/system_ext/priv-app/PcInstaller/PcInstaller.apk" ]'
  check "pc-installd service present" '[ -x "$SYS_ROOT/system/system_ext/bin/pc-installd" ]'
else
  echo "  NOTE  SYS_ROOT not set: build.prop and installer presence checks skipped (set SYS_ROOT to an extracted system root)"
fi

echo
echo "Result: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
