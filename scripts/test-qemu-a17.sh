#!/usr/bin/env bash
# QEMU test for the ZineROM PC Alpha 2 (Android 17) ISO.
# Software emulation (TCG) only: the build sandbox has no /dev/kvm.
# MODE=uefi (default): OVMF UEFI firmware boots the ISO through GRUB.
# MODE=direct: QEMU loads the ISO's kernel + initrd directly (serial log), for diagnostics.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ISO="${1:-$ROOT/out/ZineROM-PC-Alpha2-A17-x86_64.iso}"
MODE="${MODE:-uefi}"
QTIME="${QTIME:-600}"
SHOT_EVERY="${SHOT_EVERY:-30}"
MEM="${MEM:-4096}"
CPUS="${CPUS:-2}"
OUTDIR="${OUTDIR:-$ROOT/out/qemu-a17}"
QEMU="${QEMU:-qemu-system-x86_64}"
OVMF_CODE="${OVMF_CODE:-/usr/share/OVMF/OVMF_CODE_4M.fd}"
OVMF_VARS="${OVMF_VARS:-/usr/share/OVMF/OVMF_VARS_4M.fd}"
KERNEL="${KERNEL:-/tmp/work/inspect/kernel}"
INITRD="${INITRD:-/tmp/work/inspect/initrd.img}"

[ -n "${QEMU_MODULE_DIR:-}" ] && export QEMU_MODULE_DIR
QARGS=()
[ -n "${QEMU_DATA:-}" ] && QARGS+=(-L "$QEMU_DATA")

mkdir -p "$OUTDIR"
rm -f "$OUTDIR"/screen-*.ppm "$OUTDIR"/serial.log "$OUTDIR"/monitor.sock "$OUTDIR"/ovmf_vars.fd "$OUTDIR"/result.txt "$OUTDIR"/latest.png
cp "$OVMF_VARS" "$OUTDIR/ovmf_vars.fd" 2>/dev/null || true

shoot() {
  python3 - "$OUTDIR/monitor.sock" "$1" <<'PY' 2>/dev/null
import socket, sys
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(5)
s.connect(sys.argv[1]); s.recv(65536)
s.sendall(b'screendump ' + sys.argv[2].encode() + b'\n')
import time; time.sleep(0.3)
try: s.recv(65536)
except Exception: pass
s.close()
PY
}

if [ "$MODE" = direct ]; then
  [ -f "$KERNEL" ] && [ -f "$INITRD" ] || { echo "MODE=direct needs KERNEL and INITRD ($KERNEL)"; exit 2; }
  APPEND="androidboot.hardware=pc androidboot.selinux=permissive firmware_class.path=/vendor/firmware console=tty0 loglevel=7 printk.devkmsg=on pc.src=lineage pc.live=1 pc.id=live 8250.nr_uarts=4 console=ttyS0,115200"
  "$QEMU" "${QARGS[@]}" -M q35 -cpu max -smp "$CPUS" -m "$MEM" -display none -vga std \
    -kernel "$KERNEL" -initrd "$INITRD" -append "$APPEND" \
    -drive "file=$ISO,media=cdrom,readonly=on,if=none,id=cd0" -device ide-cd,drive=cd0 \
    -serial "file:$OUTDIR/serial.log" \
    -monitor "unix:$OUTDIR/monitor.sock,server=on,wait=off" \
    -no-reboot >"$OUTDIR/qemu.log" 2>&1 &
else
  [ -f "$ISO" ] || { echo "ISO not found: $ISO"; exit 2; }
  "$QEMU" "${QARGS[@]}" -M q35 -cpu max -smp "$CPUS" -m "$MEM" -display none -vga std \
    -drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE" \
    -drive "if=pflash,format=raw,file=$OUTDIR/ovmf_vars.fd" \
    -boot d -cdrom "$ISO" \
    -serial "file:$OUTDIR/serial.log" \
    -monitor "unix:$OUTDIR/monitor.sock,server=on,wait=off" \
    -no-reboot >"$OUTDIR/qemu.log" 2>&1 &
fi
QPID=$!
echo "[qemu-a17] mode=$MODE qemu pid=$QPID"

t=0; n=0
while [ "$t" -lt "$QTIME" ]; do
  sleep "$SHOT_EVERY" & SP=$!
  wait "$SP" 2>/dev/null
  t=$((t + SHOT_EVERY))
  if ! kill -0 "$QPID" 2>/dev/null; then echo "[qemu-a17] qemu exited at t=${t}s"; break; fi
  n=$((n + 1))
  shoot "$OUTDIR/screen-$(printf '%03d' "$n").ppm"
  sbytes=$(stat -c %s "$OUTDIR/serial.log" 2>/dev/null || echo 0)
  echo "[qemu-a17] t=${t}s shots=$n serial_bytes=$sbytes"
done

kill "$QPID" 2>/dev/null; sleep 1; kill -9 "$QPID" 2>/dev/null

python3 - "$OUTDIR" "$MODE" <<'PY'
import glob, hashlib, os, re, sys, zlib, struct
outdir, mode = sys.argv[1], sys.argv[2]
shots = sorted(glob.glob(os.path.join(outdir, 'screen-*.ppm')))
frames = {}
for p in shots:
    frames.setdefault(hashlib.sha256(open(p, 'rb').read()).hexdigest()[:10], []).append(os.path.basename(p))
serial = open(os.path.join(outdir, 'serial.log'), 'rb').read().decode('latin1', 'replace') if os.path.exists(os.path.join(outdir, 'serial.log')) else ''
lines = []
lines.append(f'mode={mode}')
lines.append(f'screenshots={len(shots)} distinct_frames={len(frames)}')
for h, v in frames.items():
    lines.append(f'  frame {h}: {len(v)} shots ({v[0]}..{v[-1]})')
for key in ['Linux version', 'pc-init', 'init: ', 'android', 'Attempted to kill init', 'Kernel panic', 'lineage', 'ZineROM', 'No such file', 'Booting']:
    hits = [m.start() for m in re.finditer(re.escape(key), serial, re.I)]
    if hits:
        lines.append(f'serial contains {key!r}: {len(hits)} hits')
if shots:
    d = open(shots[-1], 'rb').read(); parts = d.split(b'\n', 3); w, h = map(int, parts[1].split()); px = parts[3]
    raw = b''.join(b'\x00' + px[y*w*3:(y+1)*w*3] for y in range(h))
    def chunk(t, data):
        c = struct.pack('>I', len(data)) + t + data
        return c + struct.pack('>I', zlib.crc32(t + data) & 0xffffffff)
    open(os.path.join(outdir, 'latest.png'), 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw, 6)) + chunk(b'IEND', b''))
    lines.append(f'latest.png written ({w}x{h})')
ok = len(frames) >= 2 and 'Kernel panic' not in serial
lines.append(f'result: {"BOOT-SIGNAL" if ok else "INCONCLUSIVE"} (>=2 distinct frames, no kernel panic in serial)')
txt = '\n'.join(lines) + '\n'
open(os.path.join(outdir, 'result.txt'), 'w').write(txt)
print(txt)
PY
