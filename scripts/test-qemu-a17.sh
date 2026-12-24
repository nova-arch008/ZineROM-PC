#!/usr/bin/env bash
# QEMU diagnostic test for the ZineROM PC Ultra Stable Edition ISO.
# Software emulation (TCG) only: the build sandbox has no /dev/kvm.
# MODE=uefi (default): OVMF UEFI firmware boots the ISO through GRUB.
# MODE=direct: QEMU loads the ISO's kernel + initrd directly (serial log), for diagnostics.
#
# Graphics match the upstream QEMU/KVM test VM: virtio-vga-gl (virgl 3D).
# In CI there is no GPU, so QEMU uses SDL OpenGL on Xvfb with Mesa llvmpipe on the
# host. The guest therefore does not draw with its own llvmpipe under TCG; that
# path took longer than Android's 70 s Watchdog and killed system_server during
# DisplayManagerService.onBootPhase (see KNOWN_ISSUES.md).
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ISO="${1:-$ROOT/out/ZineROM-PC-UltraStable-x86_64.iso}"
MODE="${MODE:-uefi}"
QTIME="${QTIME:-1800}"
SHOT_EVERY="${SHOT_EVERY:-60}"
MEM="${MEM:-4096}"
CPUS="${CPUS:-2}"
RES="${RES:-1280x800}"
OUTDIR="${OUTDIR:-$ROOT/out/qemu-stable}"
QEMU="${QEMU:-qemu-system-x86_64}"
OVMF_CODE="${OVMF_CODE:-/usr/share/OVMF/OVMF_CODE_4M.fd}"
OVMF_VARS="${OVMF_VARS:-/usr/share/OVMF/OVMF_VARS_4M.fd}"
KERNEL="${KERNEL:-/tmp/work/inspect/kernel}"
INITRD="${INITRD:-/tmp/work/inspect/initrd.img}"

[ -n "${QEMU_MODULE_DIR:-}" ] && export QEMU_MODULE_DIR
QARGS=()
[ -n "${QEMU_DATA:-}" ] && QARGS+=(-L "$QEMU_DATA")

mkdir -p "$OUTDIR"
rm -f "$OUTDIR"/screen-*.ppm "$OUTDIR"/serial.log "$OUTDIR"/monitor.sock \
  "$OUTDIR"/ovmf_vars.fd "$OUTDIR"/result.txt "$OUTDIR"/latest.png \
  "$OUTDIR"/guest-ram-low.bin "$OUTDIR"/ram-markers.txt "$OUTDIR"/qemu.log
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

# QEMU's SDL OpenGL display needs an X display with GLX. Use the caller's
# display (xvfb-run) or start a private Xvfb. LIBGL_ALWAYS_SOFTWARE uses the
# host CPU for virgl, not the emulated guest CPU.
XVFB_PID=""
if [ -z "${DISPLAY:-}" ]; then
  command -v Xvfb >/dev/null 2>&1 || {
    echo "[qemu-a17] ERROR: no DISPLAY and Xvfb not found; cannot use virtio-vga-gl" >&2
    exit 2
  }
  XNUM=""
  for n in 99 98 97 96 95; do
    if [ ! -e "/tmp/.X11-unix/X$n" ] && [ ! -e "/tmp/.X$n-lock" ]; then XNUM="$n"; break; fi
  done
  [ -n "$XNUM" ] || { echo "[qemu-a17] ERROR: no free Xvfb display" >&2; exit 2; }
  Xvfb ":$XNUM" -screen 0 "${RES}x24" -nolisten tcp +extension GLX >"$OUTDIR/xvfb.log" 2>&1 &
  XVFB_PID=$!
  export DISPLAY=":$XNUM"
  sleep 1
  if ! kill -0 "$XVFB_PID" 2>/dev/null; then
    echo "[qemu-a17] ERROR: Xvfb failed to start" >&2
    cat "$OUTDIR/xvfb.log" >&2
    exit 2
  fi
fi
export LIBGL_ALWAYS_SOFTWARE="${LIBGL_ALWAYS_SOFTWARE:-1}"
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-dummy}"
export LLVM_LIB_DIR="${LLVM_LIB_DIR:-/usr/lib/x86_64-linux-gnu}"

cleanup() {
  [ -n "${QPID:-}" ] && kill "$QPID" 2>/dev/null
  [ -n "$XVFB_PID" ] && kill "$XVFB_PID" 2>/dev/null
}
trap cleanup EXIT

QCOMMON=(-M q35,vmport=off -cpu max -smp "$CPUS" -m "$MEM"
  -display sdl,gl=on -device "virtio-vga-gl,xres=${RES%x*},yres=${RES#*x}"
  -global ICH9-LPC.disable_s3=1 -global ICH9-LPC.disable_s4=1
  -nic none -name "ZineROM PC Ultra Stable")

if [ "$MODE" = direct ]; then
  [ -f "$KERNEL" ] && [ -f "$INITRD" ] || { echo "MODE=direct needs KERNEL and INITRD ($KERNEL)"; exit 2; }
  APPEND="androidboot.hardware=pc androidboot.selinux=permissive firmware_class.path=/vendor/firmware console=tty0 loglevel=7 printk.devkmsg=on pc.src=lineage pc.live=1 pc.id=live 8250.nr_uarts=4 console=ttyS0,115200"
  "$QEMU" "${QARGS[@]}" "${QCOMMON[@]}" \
    -kernel "$KERNEL" -initrd "$INITRD" -append "$APPEND" \
    -drive "file=$ISO,media=cdrom,readonly=on,if=none,id=cd0" -device ide-cd,drive=cd0 \
    -serial "file:$OUTDIR/serial.log" \
    -monitor "unix:$OUTDIR/monitor.sock,server=on,wait=off" \
    -no-reboot >"$OUTDIR/qemu.log" 2>&1 &
else
  [ -f "$ISO" ] || { echo "ISO not found: $ISO"; exit 2; }
  "$QEMU" "${QARGS[@]}" "${QCOMMON[@]}" \
    -drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE" \
    -drive "if=pflash,format=raw,file=$OUTDIR/ovmf_vars.fd" \
    -boot d -cdrom "$ISO" \
    -serial "file:$OUTDIR/serial.log" \
    -monitor "unix:$OUTDIR/monitor.sock,server=on,wait=off" \
    -no-reboot >"$OUTDIR/qemu.log" 2>&1 &
fi
QPID=$!
echo "[qemu-a17] mode=$MODE qemu pid=$QPID display=$DISPLAY graphics=virtio-vga-gl cpus=$CPUS mem=$MEM"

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

# Copy the low 1.25 GiB of guest RAM while QEMU is still alive. With the 4 GiB
# guest used here this contains the Android logcat ring and system_server ANR
# stacks, so the result can detect the Watchdog kill and the blocked display
# call instead of treating a boot animation frame as success.
if kill -0 "$QPID" 2>/dev/null; then
  python3 - "$OUTDIR/monitor.sock" "$OUTDIR/guest-ram-low.bin" <<'PY' || true
import os, socket, sys, time
sock, out = sys.argv[1], sys.argv[2]
try:
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.settimeout(5)
    s.connect(sock); s.recv(65536)
    s.sendall(f'pmemsave 0 0x50000000 "{out}"\n'.encode())
    deadline = time.time() + 30
    while time.time() < deadline:
        if os.path.exists(out) and os.path.getsize(out) == 0x50000000:
            break
        time.sleep(0.5)
    s.close()
except Exception:
    pass
PY
fi

kill "$QPID" 2>/dev/null; sleep 1; kill -9 "$QPID" 2>/dev/null
[ -n "$XVFB_PID" ] && { kill "$XVFB_PID" 2>/dev/null; XVFB_PID=""; }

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

ram_path = os.path.join(outdir, 'guest-ram-low.bin')
ram = b''
if os.path.exists(ram_path):
    ram = open(ram_path, 'rb').read()
ram_markers = {
    'watchdog_kill': b'WATCHDOG KILLING SYSTEM PROCESS',
    'watchdog_blocked': b'Blocked in handler on main thread (main) for 70s',
    'displaymanager_blocked': b'DisplayManagerService.onBootPhase',
    'boot_display_call': b'getBootDisplayModeSupport',
    'surfaceflinger_compose': b'Output::composeSurfaces',
    'surfaceflinger_bootanim': b'SurfaceFlinger: Enter boot animation',
    'drmhwc_fb_error': b'could not create drm fb',
    'boot_completed_marker': b'sys.boot_completed',
}
counts = {k: ram.count(v) for k, v in ram_markers.items()}
if ram:
    lines.append(f'guest_ram_low_bytes={len(ram)}')
    lines.append('guest_ram_markers=' + ' '.join(f'{k}={v}' for k, v in counts.items()))
else:
    lines.append('guest_ram_low_bytes=0 (no RAM dump)')
with open(os.path.join(outdir, 'ram-markers.txt'), 'w') as f:
    for k, v in counts.items():
        f.write(f'{k} {v}\n')
try:
    os.remove(ram_path)
except OSError:
    pass

desktop_like = False
if shots:
    d = open(shots[-1], 'rb').read(); parts = d.split(b'\n', 3); w, h = map(int, parts[1].split()); px = parts[3]
    nb = sum(1 for i in range(0, len(px), 3) if px[i] or px[i+1] or px[i+2])
    cols = len(set(px[i:i+3] for i in range(0, len(px), 3)))
    frac = nb / float(w * h)
    desktop_like = frac >= 0.08 and cols >= 64
    lines.append(f'latest_frame: {w}x{h} nonblack_pixels={nb} nonblack_fraction={frac:.4f} distinct_colors={cols} desktop_like={desktop_like}')
    raw = b''.join(b'\x00' + px[y*w*3:(y+1)*w*3] for y in range(h))
    def chunk(t, data):
        c = struct.pack('>I', len(data)) + t + data
        return c + struct.pack('>I', zlib.crc32(t + data) & 0xffffffff)
    open(os.path.join(outdir, 'latest.png'), 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw, 6)) + chunk(b'IEND', b''))
    lines.append(f'latest.png written ({w}x{h})')

panic = 'Kernel panic' in serial or 'Attempted to kill init' in serial
watchdog = counts['watchdog_kill'] > 0 or counts['watchdog_blocked'] > 0
blocked_display = counts['displaymanager_blocked'] > 0 or counts['boot_display_call'] > 0
if panic:
    status = 'FAIL-KERNEL-PANIC'
elif watchdog or blocked_display:
    status = 'FAIL-DISPLAY-WATCHDOG'
elif desktop_like:
    status = 'ANDROID-DESKTOP-SIGNAL'
elif counts['surfaceflinger_bootanim'] > 0 or (shots and not desktop_like):
    status = 'BOOT-ANIMATION-ONLY'
else:
    status = 'INCONCLUSIVE'
ok = status == 'ANDROID-DESKTOP-SIGNAL'
lines.append(f'result: {status} (desktop-like frame={desktop_like}, panic={panic}, watchdog_or_display_block={watchdog or blocked_display})')
txt = '\n'.join(lines) + '\n'
open(os.path.join(outdir, 'result.txt'), 'w').write(txt)
print(txt)
sys.exit(0 if ok else 1)
PY
exit $?
