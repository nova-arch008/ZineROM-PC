#!/usr/bin/env bash
# ZineROM PC Ultra Stable Edition - static safety, tuning and hardware-path audit.
# This is static evidence from the pinned image only. It is NOT a laptop test.
# Covers: installer safety, partition target rules, zram/scheduler tuning,
# graphics/audio/network/input modules and firmware, and system image files.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=/dev/null
source "$ROOT/config/base-stable.env"

SYS_ROOT="${SYS_ROOT:-$ROOT/work/sysroot}"
REPORT="${REPORT:-$ROOT/out/stable-static-report.txt}"
PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/zr-stable-static.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$(dirname "$REPORT")"
exec > >(tee "$REPORT") 2>&1

ok() { PASS=$((PASS + 1)); printf '  PASS  %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$1"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

echo "ZineROM PC Ultra Stable Edition - static audit"
echo "SYS_ROOT=$SYS_ROOT"
[ -d "$SYS_ROOT/system" ] || { echo "SYS_ROOT/system not found"; exit 2; }

find_sys() { find "$SYS_ROOT/system" -first-match 2>/dev/null; }

# --- installer safety (static strings only) --------------------------------
APK="$SYS_ROOT/system/system_ext/priv-app/PcInstaller/PcInstaller.apk"
DAEMON="$SYS_ROOT/system/system_ext/bin/pc-installd"
check "PcInstaller APK exists" '[ -f "$APK" ]'
check "pc-installd exists" '[ -x "$DAEMON" ]'
if [ -f "$APK" ]; then
  unzip -p "$APK" 'classes*.dex' 2>/dev/null | strings > "$TMP/dex.txt"
  unzip -p "$APK" 'resources.arsc' 2>/dev/null | strings > "$TMP/res.txt"
fi
if [ -x "$DAEMON" ]; then strings "$DAEMON" > "$TMP/daemon.txt"; fi
check "installer rejects BitLocker targets" 'grep -qi "BitLocker" "$TMP/dex.txt" && grep -qi "BitLocker" "$TMP/res.txt"'
check "installer rejects LUKS / encrypted targets" 'grep -qi "LUKS" "$TMP/dex.txt" && grep -qi "encrypted" "$TMP/res.txt"'
check "installer rejects LVM targets" 'grep -q "LineageOS cannot read LVM volumes" "$TMP/res.txt"'
check "installer rejects RAID targets" 'grep -qi "RAID" "$TMP/dex.txt" && grep -qi "RAID" "$TMP/res.txt"'
check "installer has explicit confirmation before writing" 'grep -q "Nothing is written until you press Install" "$TMP/res.txt"'
check "installer states existing files on target partition are not erased" 'grep -q "Your files on this partition will not be erased" "$TMP/res.txt"'
check "installer identifies Windows / EFI boot handling" 'grep -q "EFI/LineageOS/grubx64.efi" "$TMP/daemon.txt" && grep -q "EFI/Microsoft/Boot/bootmgfw.efi" "$TMP/daemon.txt" && grep -q "Windows Boot Manager" "$TMP/daemon.txt"'
check "installer refuses live USB target (pc-installd strings)" 'grep -q "install-live.id" "$TMP/daemon.txt"'
check "pc-installd writes UEFI boot files in EFI/LineageOS" 'grep -q "EFI/LineageOS" "$TMP/daemon.txt" && grep -q "shimx64.efi" "$TMP/daemon.txt"'
check "pc-installd writes boot entries and has no AUTO_INSTALL path" 'grep -q "EFI/LineageOS/grubx64.efi" "$TMP/daemon.txt" && ! grep -qi "AUTO_INSTALL" "$TMP/daemon.txt"'

# --- 90 GB target rule in docs ---------------------------------------------
check "INSTALLATION.md documents the dedicated 90 GB partition" 'grep -q "90 GB" "$ROOT/INSTALLATION.md"'
check "README.md documents the dedicated 90 GB partition" 'grep -q "90 GB" "$ROOT/README.md"'
check "README.md preserves Windows / ESP warning" 'grep -qi "EFI System Partition" "$ROOT/README.md" && grep -qi "Windows" "$ROOT/README.md"'

# --- memory and scheduler tuning (upstream defaults) ------------------------
TUNING="$SYS_ROOT/system/vendor/etc/init/init.pc.tuning.rc"
check "zram tuning file present" '[ -f "$TUNING" ]'
check "zram uses auto mode by default (half RAM)" 'grep -q "fstab.zram.\${persist.sys.pc.zram:-auto}" "$TUNING" && grep -qi "half the RAM" "$SYS_ROOT/system/vendor/etc/fstab.zram.auto"'
check "zram uses zstd compression" 'grep -qi "zstd" "$SYS_ROOT/system/vendor/etc/fstab.zram.auto"'
check "zram auto/25/50 fstab files present" '[ -f "$SYS_ROOT/system/vendor/etc/fstab.zram.auto" ] && [ -f "$SYS_ROOT/system/vendor/etc/fstab.zram.25" ] && [ -f "$SYS_ROOT/system/vendor/etc/fstab.zram.50" ]'
check "no swap read-ahead (page-cluster 0)" 'grep -q "page-cluster 0" "$TUNING"'
check "rotational HDD uses BFQ scheduler" 'grep -q "echo bfq" "$SYS_ROOT/system/vendor/bin/pc-drivers.sh" && grep -q "rotational" "$SYS_ROOT/system/vendor/bin/pc-drivers.sh"'
check "upstream tuning does not set overclock or undervolt options" '! grep -qiE "overclock|undervolt|msr|power_limit" "$TUNING"'

# --- hardware module and firmware presence (static only) --------------------
for m in i915 amdgpu radeon snd-hda-intel iwlwifi iwlmvm ath10k_pci rtw88_8821ce r8169 elan_i2c i2c-hid-acpi btusb; do
  check "kernel module $m.ko present" "find \"$SYS_ROOT/system\" -name '$m.ko' | grep -q ."
done
for f in 'i915/kbl_dmc_ver1_01.bin.xz' 'i915/kbl_guc_ver9_39.bin.xz' 'i915/kbl_huc_4.0.0.bin.xz' \
         'amdgpu/polaris12_smc.bin.xz' 'intel/iwlwifi/iwlwifi-7265D-29.ucode.xz' \
         'intel/iwlwifi/iwlwifi-3160-17.ucode.xz' 'ath10k/QCA9377/hw1.0/firmware-5.bin.xz' \
         'rtw88/rtw8821c_fw.bin.xz'; do
  check "firmware $f present" "find \"$SYS_ROOT/system/vendor/firmware\" -path '*/$f' | grep -q ."
done
check "drm_hwcomposer init present" '[ -f "$SYS_ROOT/system/vendor/etc/init/hwc3-drm.rc" ]'
check "minigbm Mesa allocator init present" '[ -f "$SYS_ROOT/system/vendor/etc/init/allocator_gbm_mesa.rc" ]'
check "Mesa GLES library present" 'find "$SYS_ROOT/system" -name "libGLESv2_mesa.so" | grep -q .'
check "Power HAL init present" '[ -f "$SYS_ROOT/system/vendor/etc/init/power-pc.rc" ]'
check "audio HAL script present" '[ -x "$SYS_ROOT/system/vendor/bin/pc-audio.sh" ]'
check "Wi-Fi / network control script present" '[ -x "$SYS_ROOT/system/system_ext/bin/pc-netctl.sh" ]'

# --- QEMU diagnostic harness must use the upstream-compatible 3D path --------
QF="$ROOT/scripts/test-qemu-a17.sh"
WF="$ROOT/.github/workflows/stable-edition-iso.yml"
check "QEMU test uses virtio-vga-gl (upstream QEMU 3D path)" 'grep -q "virtio-vga-gl" "$QF" && ! grep -q -- "-vga std" "$QF"'
check "QEMU test uses SDL OpenGL display and software GL host" 'grep -q -- "-display sdl,gl=on" "$QF" && grep -q "LIBGL_ALWAYS_SOFTWARE" "$QF"'
check "QEMU test disables S3/S4 for virtio-gpu like upstream run_vm.sh" 'grep -q "disable_s3=1" "$QF" && grep -q "disable_s4=1" "$QF"'
check "QEMU test detects Watchdog and blocked DisplayManagerService" 'grep -q "WATCHDOG KILLING SYSTEM PROCESS" "$QF" && grep -q "DisplayManagerService.onBootPhase" "$QF"'
check "QEMU test requires a desktop-like frame, not only boot animation" 'grep -q "ANDROID-LAUNCHER-VERIFIED" "$QF" && grep -q "BOOT-ANIMATION-ONLY" "$QF" && grep -q "desktop_like" "$QF"'
check "QEMU test boots the ADB diagnostics entry with a user-mode NIC and host forward" 'grep -q "androidboot.pc.adb=1" "$QF" && grep -q "hostfwd=tcp:127.0.0.1" "$QF" && grep -q "ADB over the network" "$QF"'
check "QEMU test drives Setup Wizard over ADB and requires launcher + app open" 'grep -q "qemu-desktop-drive.py" "$QF" && grep -q "desktop-state.txt" "$QF" && grep -q "uiautomator dump" "$ROOT/scripts/qemu-desktop-drive.py" && grep -q "launcher_verified" "$ROOT/scripts/qemu-desktop-drive.py" && grep -q "android.settings.SETTINGS" "$ROOT/scripts/qemu-desktop-drive.py"'
check "QEMU test crops frames to the QEMU window on a larger Xvfb root" 'grep -q "get_geom" "$QF" && grep -q "XVFB_RES" "$QF" && grep -q "xdotool" "$QF"'
check "CI installs adb, xdotool and x11-utils for desktop automation" 'grep -q " adb " "$WF" && grep -q "xdotool" "$WF" && grep -q "x11-utils" "$WF"'
check "CI uploads automation logs, state and screenshots" 'grep -q "automation.log" "$WF" && grep -q "desktop-state.txt" "$WF" && grep -q "adb-launcher.png" "$WF" && grep -q "adb-settings.png" "$WF"'
check "CI installs QEMU OpenGL/GUI modules, Xvfb and Mesa for virtio-vga-gl" 'grep -q "qemu-system-modules-opengl" "$WF" && grep -q "qemu-system-gui" "$WF" && grep -q "xvfb" "$WF" && grep -q "libgl1-mesa-dri" "$WF"'
check "QEMU test captures GL frames from Xvfb with xwd (screendump has no surface)" 'grep -q "xwd -display" "$QF" && grep -q "x11-apps" "$WF"'
check "QEMU test counts only dynamic Watchdog kill log, not static framework literal" 'grep -q "watchdog_kill_log" "$QF" && grep -q "watchdog_actual" "$QF"'
check "CI uploads QEMU RAM marker/context and display logs for diagnosis" 'grep -q "ram-context.txt" "$WF" && grep -q "xvfb.log" "$WF" && grep -q "capture.log" "$WF"'
check "CI does not swallow QEMU diagnostic failures" '! grep -q "test-qemu-a17.sh.*|| true" "$WF"'

echo
echo "Static audit result: $PASS passed, $FAIL failed"
echo "NOTE: static evidence only; no hardware driver, desktop, reboot, shutdown or installation was tested on the laptop."
[ "$FAIL" -eq 0 ]
