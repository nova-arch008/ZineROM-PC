#!/usr/bin/env bash
# Build the ZineROM PC Experimental (Android 17) ISO.
# Remasters the pinned, verified upstream LineageOS 24.0 for PCs live ISO:
# keeps the signed kernel, initrd, system.img, shim, GRUB and boot records
# byte-identical; replaces the GRUB menu, the Secure Boot note and adds a
# ZineROM Experimental readme.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=/dev/null
source "$ROOT/config/base-experimental.env"

CACHE="${CACHE:-/tmp/work/dl}"
OUT="${OUT:-$ROOT/out}"
WORK="${WORK:-/tmp/work/experimental}"
XORRISO="${XORRISO:-xorriso}"
BASE="${BASE:-$CACHE/$BASE_ISO_NAME}"

log() { printf '[build-experimental] %s\n' "$*"; }
die() { printf '[build-experimental] ERROR: %s\n' "$*" >&2; exit 1; }

mkdir -p "$CACHE" "$OUT" "$WORK"
command -v "$XORRISO" >/dev/null 2>&1 || die "xorriso not found"

if [ ! -f "$BASE" ]; then
  log "downloading $BASE_ISO_URL"
  curl -fL --retry 3 --retry-delay 2 -o "$BASE.part" "$BASE_ISO_URL" || die "download failed"
  mv "$BASE.part" "$BASE"
fi

size="$(stat -c %s "$BASE")"
[ "$size" = "$BASE_ISO_SIZE" ] || die "base ISO size $size != expected $BASE_ISO_SIZE"
printf '%s  %s\n' "$BASE_ISO_SHA256" "$BASE" | sha256sum -c - || die "base ISO SHA-256 mismatch"
log "base ISO verified: $BASE_ISO_NAME ($size bytes)"

# loopback.cfg (Ventoy GRUB2 mode and similar loaders): same menu, plus
# iso-scan/filename=${iso_path} on every linux line.
sed '/^[[:space:]]*linux /s/$/ iso-scan\/filename=${iso_path}/' \
  "$ROOT/overlay/experimental/grub.cfg" > "$WORK/loopback.cfg"

OUTISO="$OUT/ZineROM-PC-Experimental-x86_64.iso"
rm -f "$OUTISO" "$OUTISO.sha256"
log "remastering with xorriso"
"$XORRISO" -indev "$BASE" -outdev "$OUTISO" \
  -boot_image any replay \
  -map "$ROOT/overlay/experimental/grub.cfg" /boot/grub/grub.cfg \
  -map "$WORK/loopback.cfg" /boot/grub/loopback.cfg \
  -map "$ROOT/overlay/experimental/SECURE_BOOT.txt" /lineage/SECURE_BOOT.txt \
  -map "$ROOT/overlay/experimental/SECURE_BOOT.txt" /SECURE_BOOT.txt \
  -map "$ROOT/overlay/experimental/ZINEROM_README.TXT" /ZINEROM_README.TXT \
  -commit > "$WORK/xorriso.log" 2>&1 || { tail -20 "$WORK/xorriso.log" >&2; die "xorriso failed"; }

grep -q "completed successfully" "$WORK/xorriso.log" || { tail -20 "$WORK/xorriso.log" >&2; die "xorriso did not finish"; }

(cd "$OUT" && sha256sum "$(basename "$OUTISO")" > "$(basename "$OUTISO").sha256")
log "built $OUTISO ($(stat -c %s "$OUTISO") bytes)"
cat "$OUTISO.sha256"
