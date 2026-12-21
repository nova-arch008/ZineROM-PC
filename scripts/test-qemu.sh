#!/usr/bin/env bash
# ZineROM PC Alpha 1 - QEMU UEFI boot test (development evidence only, level D).
# A QEMU boot is NOT physical hardware validation.
#
# Environment:
#   QEMU         qemu-system-x86_64 binary
#   OVMF_CODE    OVMF code firmware (4M)
#   OVMF_VARS    OVMF vars template (4M)
#   QTIME        seconds to let QEMU run (default 600)
#   MEM          RAM in MB (default 3072)
#   CPUS         vCPU count (default 2)
#   OUTDIR       output directory (default <repo>/out/qemu)
#   SHOT_EVERY   seconds between screenshots (default 30)
set -u

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
ISO=${1:-$ROOT/out/ZineROM-PC-Alpha1-x86_64.iso}
OUTDIR=${OUTDIR:-$ROOT/out/qemu}
QTIME=${QTIME:-600}
MEM=${MEM:-3072}
CPUS=${CPUS:-2}
SHOT_EVERY=${SHOT_EVERY:-30}
QEMU=${QEMU:-qemu-system-x86_64}
QEMU_DATA=${QEMU_DATA:-}
[ -n "${QEMU_MODULE_DIR:-}" ] && export QEMU_MODULE_DIR

[ -f "$ISO" ] || { echo "FAIL: ISO not found: $ISO" >&2; exit 1; }
command -v "$QEMU" >/dev/null 2>&1 || { echo "FAIL: $QEMU not found" >&2; exit 2; }

if [ -z "${OVMF_CODE:-}" ]; then
	for p in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/edk2/x64/OVMF_CODE.4m.fd /usr/share/OVMF/OVMF_CODE.fd; do
		[ -f "$p" ] && OVMF_CODE="$p" && break
	done
fi
if [ -z "${OVMF_VARS:-}" ]; then
	for p in /usr/share/OVMF/OVMF_VARS_4M.fd /usr/share/edk2/x64/OVMF_VARS.4m.fd /usr/share/OVMF/OVMF_VARS.fd; do
		[ -f "$p" ] && OVMF_VARS="$p" && break
	done
fi
[ -n "${OVMF_CODE:-}" ] && [ -f "$OVMF_CODE" ] || { echo "FAIL: OVMF code firmware not found (set OVMF_CODE)" >&2; exit 2; }
[ -n "${OVMF_VARS:-}" ] && [ -f "$OVMF_VARS" ] || { echo "FAIL: OVMF vars not found (set OVMF_VARS)" >&2; exit 2; }

rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"
cp "$OVMF_VARS" "$OUTDIR/OVMF_VARS.fd"
SERIAL="$OUTDIR/serial.log"
SOCK="$OUTDIR/monitor.sock"
: > "$SERIAL"

echo "[qemu] ISO: $ISO"
echo "[qemu] firmware: $OVMF_CODE"
echo "[qemu] accelerator: tcg (no KVM assumed), RAM ${MEM} MB, ${CPUS} vCPU, run time ${QTIME}s"
echo "[qemu] UEFI boot, no hard disk attached: only the Live ISO can boot."

QEMU_EXTRA=()
[ -n "$QEMU_DATA" ] && QEMU_EXTRA+=(-L "$QEMU_DATA")

"$QEMU" \
	"${QEMU_EXTRA[@]}" \
	-machine q35 -accel tcg -cpu max \
	-m "$MEM" -smp "$CPUS" \
	-drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE" \
	-drive "if=pflash,format=raw,file=$OUTDIR/OVMF_VARS.fd" \
	-cdrom "$ISO" -boot d \
	-vga std -display none \
	-netdev user,id=n0 -device e1000,netdev=n0 \
	-serial "file:$SERIAL" \
	-monitor "unix:$SOCK,server=on,wait=off" \
	-pidfile "$OUTDIR/qemu.pid" \
	>"$OUTDIR/qemu.out" 2>&1 &
QPID=$!
trap 'kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null' EXIT

for _ in $(seq 1 30); do [ -S "$SOCK" ] && break; sleep 1; done
[ -S "$SOCK" ] || { echo "FAIL: QEMU monitor socket did not appear" >&2; cat "$OUTDIR/qemu.out" >&2; exit 2; }

shot() {
	python3 - "$SOCK" "$OUTDIR/$1" <<'PY'
import socket, sys, time
sock_path, out = sys.argv[1], sys.argv[2]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(10)
s.connect(sock_path)
try:
    s.recv(4096)
except Exception:
    pass
s.sendall((f"screendump {out}\n").encode())
time.sleep(0.3)
s.close()
PY
}

elapsed=0
shotno=0
python3 - "$SOCK" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(10); s.connect(sys.argv[1])
s.sendall(b"info status\n"); time.sleep(0.2)
try:
    print("[qemu] monitor:", s.recv(4096).decode(errors="replace").strip().replace("\r", " "))
except Exception:
    pass
s.close()
PY

while [ "$elapsed" -lt "$QTIME" ]; do
	if ! kill -0 "$QPID" 2>/dev/null; then
		echo "[qemu] QEMU exited early after ${elapsed}s"
		break
	fi
	shotno=$((shotno + 1))
	shot "$(printf 'screen-%03d.ppm' "$shotno")"
	sleep "$SHOT_EVERY"
	elapsed=$((elapsed + SHOT_EVERY))
	echo "[qemu] t=${elapsed}s screenshots=$shotno serial_bytes=$(stat -c %s "$SERIAL" 2>/dev/null || echo 0)"
done

# graceful power off
python3 - "$SOCK" <<'PY'
import socket, sys
try:
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(5); s.connect(sys.argv[1])
    s.sendall(b"quit\n")
    s.close()
except Exception:
    pass
PY
sleep 2
kill "$QPID" 2>/dev/null || true
wait "$QPID" 2>/dev/null || true
trap - EXIT

echo "[qemu] analysing logs and screenshots ..."
python3 - "$OUTDIR" <<'PY'
import glob, os, sys
out = sys.argv[1]
serial = open(os.path.join(out, "serial.log"), "rb").read().decode("utf-8", "replace")
open(os.path.join(out, "serial.txt"), "w").write(serial)
markers = {
    "kernel 6.1 line": "Linux version 6.1",
    "initrd found install": "Found at",
    "Android init started": "init:",
    "Bliss/Android-x86 text art": "Blissful",
    "EFI stub / GRUB": "EFI stub",
    "Kernel panic": "Kernel panic",
}
found = {}
for name, text in markers.items():
    found[name] = text in serial
print("[qemu] serial log bytes:", len(serial))
for k, v in found.items():
    print(f"[qemu] serial marker {k}: {'YES' if v else 'no'}")
pics = sorted(glob.glob(os.path.join(out, "screen-*.ppm")))
nonblack = 0
for p in pics:
    try:
        with open(p, "rb") as f:
            data = f.read()
        header_end = data.find(b"255\n") + 4
        px = data[header_end:]
        sample = px[::997]
        colored = sum(1 for i in range(0, len(sample) - 2, 3) if max(sample[i], sample[i+1], sample[i+2]) > 24)
        frac = colored / max(1, len(sample) // 3)
        if frac > 0.01:
            nonblack += 1
        last = (os.path.basename(p), round(frac, 3))
    except Exception as e:
        last = (os.path.basename(p), f"error {e}")
print("[qemu] screenshots:", len(pics), "with visible content:", nonblack, "last:", last if pics else None)
ok = found["kernel 6.1 line"] and nonblack > 0
print("[qemu] RESULT:", "BOOT ACTIVITY OBSERVED (QEMU only, not physical hardware)" if ok else "NO CONFIRMED BOOT IN QEMU")
sys.exit(0 if ok else 3)
PY
RC=$?
echo "[qemu] outputs kept in $OUTDIR"
exit $RC
