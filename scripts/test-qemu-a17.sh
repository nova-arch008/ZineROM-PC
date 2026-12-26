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
#
# QEMU screendump returns "no surface" on GL scanouts (virtio-vga-gl), so frames
# are captured from the Xvfb root window with xwd and converted to PPM here.
#
# Desktop verification (diagnostic only): the VM boots the GRUB diagnostics entry
# "Debug: ADB over the network (TCP 5555)" with a user-mode NIC. The helper
# scripts/qemu-desktop-drive.py approves the ADB key on screen, steps through the
# PC Setup Wizard with UI Automator dumps, and requires the real launcher to be
# visible and Settings to open and return home. Without that evidence the run
# fails; QEMU never counts as laptop evidence.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ISO="${1:-$ROOT/out/ZineROM-PC-UltraStable-x86_64.iso}"
MODE="${MODE:-uefi}"
QTIME="${QTIME:-1800}"
SHOT_EVERY="${SHOT_EVERY:-60}"
MEM="${MEM:-4096}"
CPUS="${CPUS:-2}"
RES="${RES:-1280x800}"
XVFB_RES="${XVFB_RES:-1920x1200}"
OUTDIR="${OUTDIR:-$ROOT/out/qemu-stable}"
ENABLE_ADB_AUTOMATION="${ENABLE_ADB_AUTOMATION:-1}"
ADB_PORT="${ADB_PORT:-15555}"
ADB="${ADB:-adb}"
QEMU="${QEMU:-qemu-system-x86_64}"
OVMF_CODE="${OVMF_CODE:-/usr/share/OVMF/OVMF_CODE_4M.fd}"
OVMF_VARS="${OVMF_VARS:-/usr/share/OVMF/OVMF_VARS_4M.fd}"
KERNEL="${KERNEL:-/tmp/work/inspect/kernel}"
INITRD="${INITRD:-/tmp/work/inspect/initrd.img}"

[ -n "${QEMU_MODULE_DIR:-}" ] && export QEMU_MODULE_DIR
QARGS=()
[ -n "${QEMU_DATA:-}" ] && QARGS+=(-L "$QEMU_DATA")

mkdir -p "$OUTDIR"
rm -f "$OUTDIR"/screen-*.ppm "$OUTDIR"/screen-*.xwd "$OUTDIR"/serial.log \
  "$OUTDIR"/monitor.sock "$OUTDIR"/qmp.sock "$OUTDIR"/ovmf_vars.fd "$OUTDIR"/result.txt \
  "$OUTDIR"/latest.png "$OUTDIR"/guest-ram-low.bin "$OUTDIR"/ram-markers.txt \
  "$OUTDIR"/ram-context.txt "$OUTDIR"/qemu.log "$OUTDIR"/xvfb.log \
  "$OUTDIR"/capture.log "$OUTDIR"/automation.log "$OUTDIR"/automation.done \
  "$OUTDIR"/automation-driver.out "$OUTDIR"/automation-ui-*.xml \
  "$OUTDIR"/desktop-state.txt "$OUTDIR"/activity-current.txt \
  "$OUTDIR"/window-geom.txt "$OUTDIR"/grub-select.log \
  "$OUTDIR"/adb-auth.png "$OUTDIR"/adb-launcher.png "$OUTDIR"/adb-launcher-home.png \
  "$OUTDIR"/adb-settings.png "$OUTDIR"/adb-last.png
cp "$OVMF_VARS" "$OUTDIR/ovmf_vars.fd" 2>/dev/null || true

command -v xwd >/dev/null 2>&1 || {
  echo "[qemu-a17] ERROR: xwd (x11-apps) not found; cannot capture Xvfb GL frames" >&2
  exit 2
}

# Find the QEMU SDL window on the Xvfb root and return "X Y W H". The Xvfb screen
# is larger than the guest so the window is never clipped; frames are cropped to
# the window for evidence and analysis.
get_geom() {
  command -v xdotool >/dev/null 2>&1 || return 0
  local name ids id geo
  for name in "ZineROM PC Ultra Stable" "ZineROM" "QEMU"; do
    ids=$(xdotool search --onlyvisible --name "$name" 2>/dev/null || true)
    for id in $ids; do
      geo=$(xdotool getwindowgeometry --shell "$id" 2>/dev/null || true)
      X=0; Y=0; WIDTH=0; HEIGHT=0
      eval "$geo" 2>/dev/null || continue
      if [ "${WIDTH:-0}" -ge 640 ] && [ "${HEIGHT:-0}" -ge 400 ]; then
        printf '%s %s %s %s\n' "$X" "$Y" "$WIDTH" "$HEIGHT"
        printf '%s %s %s %s\n' "$X" "$Y" "$WIDTH" "$HEIGHT" > "$OUTDIR/window-geom.txt" 2>/dev/null || true
        return 0
      fi
    done
  done
  return 0
}

# Capture the root window of the Xvfb display (QEMU SDL GL window), crop to the
# QEMU window and convert XWD to binary PPM. QEMU's own screendump has no surface
# on virtio-vga-gl.
shoot() {
  local out="$1" tmp="$OUTDIR/screen.tmp.xwd" geom=""
  rm -f "$tmp"
  if ! xwd -display "$DISPLAY" -root -silent -out "$tmp" 2>>"$OUTDIR/capture.log"; then
    echo "$(date -u +%T) xwd failed for $out" >>"$OUTDIR/capture.log"
    return 1
  fi
  geom="$(get_geom || true)"
  if ! python3 - "$tmp" "$out" $geom <<'PY' 2>>"$OUTDIR/capture.log"
import struct, sys
xwd, ppm = sys.argv[1], sys.argv[2]
d = open(xwd, 'rb').read()
if len(d) < 100:
    raise SystemExit('short xwd header')
h = struct.unpack('>25I', d[:100])
header_size, width, height, byte_order = h[0], h[4], h[5], h[7]
bpp, bytes_per_line, ncolors = h[11], h[12], h[19]
red_mask, green_mask, blue_mask = h[14], h[15], h[16]
off = header_size + ncolors * 12
if width == 0 or height == 0 or bpp not in (16, 24, 32) or len(d) < off + bytes_per_line * height:
    raise SystemExit(f'bad xwd geometry {width}x{height} bpp={bpp} len={len(d)}')
endian = 'little' if byte_order == 0 else 'big'
bpp_bytes = bpp // 8
cx, cy, cw, ch = 0, 0, width, height
if len(sys.argv) >= 7:
    cx, cy, cw, ch = (int(v) for v in sys.argv[3:7])
cx = max(0, min(cx, width - 1))
cy = max(0, min(cy, height - 1))
cw = max(1, min(cw, width - cx))
ch = max(1, min(ch, height - cy))

def to8(v, mask):
    if not mask:
        return 0
    shift = (mask & -mask).bit_length() - 1
    maxv = mask >> shift
    return ((v & mask) >> shift) * 255 // maxv

rows = []
for y in range(cy, cy + ch):
    row = d[off + y * bytes_per_line: off + y * bytes_per_line + width * bpp_bytes]
    out = bytearray()
    for x in range(cx, cx + cw):
        i = x * bpp_bytes
        v = int.from_bytes(row[i:i + bpp_bytes], endian)
        out += bytes((to8(v, red_mask), to8(v, green_mask), to8(v, blue_mask)))
    rows.append(bytes(out))
pix = b''.join(rows)
with open(ppm, 'wb') as f:
    f.write(f'P6\n{cw} {ch}\n255\n'.encode() + pix)
PY
  then
    echo "$(date -u +%T) xwd conversion failed for $out" >>"$OUTDIR/capture.log"
    return 1
  fi
  rm -f "$tmp"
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
  Xvfb ":$XNUM" -screen 0 "${XVFB_RES}x24" -nolisten tcp -ac +extension GLX >"$OUTDIR/xvfb.log" 2>&1 &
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
export SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-x11}"
export SDL_VIDEO_WINDOW_POS="${SDL_VIDEO_WINDOW_POS:-0,0}"
export LLVM_LIB_DIR="${LLVM_LIB_DIR:-/usr/lib/x86_64-linux-gnu}"

cleanup() {
  [ -n "${QPID:-}" ] && kill "$QPID" 2>/dev/null
  [ -n "${DRIVE_PID:-}" ] && kill "$DRIVE_PID" 2>/dev/null
  [ -n "${SELECT_PID:-}" ] && kill "$SELECT_PID" 2>/dev/null
  [ -n "$XVFB_PID" ] && kill "$XVFB_PID" 2>/dev/null
}
trap cleanup EXIT

if [ "$ENABLE_ADB_AUTOMATION" = "1" ]; then
  NETARGS=(-nic "user,model=e1000,hostfwd=tcp:127.0.0.1:${ADB_PORT}-:5555")
else
  NETARGS=(-nic none)
fi
QCOMMON=(-M q35,vmport=off -cpu max -smp "$CPUS" -m "$MEM"
  -display sdl,gl=on -device "virtio-vga-gl,xres=${RES%x*},yres=${RES#*x}"
  -global ICH9-LPC.disable_s3=1 -global ICH9-LPC.disable_s4=1
  "${NETARGS[@]}" -name "ZineROM PC Ultra Stable")
# USB tablet gives an absolute pointer so click coordinates map directly to
# guest coordinates, both over QMP and when approving the ADB dialog on screen.
if [ "$ENABLE_ADB_AUTOMATION" = "1" ]; then
  QCOMMON+=(-device qemu-xhci,id=xhci -device usb-tablet,bus=xhci.0)
  QCOMMON+=(-qmp "unix:$OUTDIR/qmp.sock,server=on,wait=off")
fi

if [ "$MODE" = direct ]; then
  [ -f "$KERNEL" ] && [ -f "$INITRD" ] || { echo "MODE=direct needs KERNEL and INITRD ($KERNEL)"; exit 2; }
  APPEND="androidboot.hardware=pc androidboot.selinux=permissive firmware_class.path=/vendor/firmware console=tty0 loglevel=7 printk.devkmsg=on pc.src=lineage pc.live=1 pc.id=live 8250.nr_uarts=4 console=ttyS0,115200"
  [ "$ENABLE_ADB_AUTOMATION" = "1" ] && APPEND="$APPEND androidboot.pc.adb=1"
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
echo "[qemu-a17] mode=$MODE qemu pid=$QPID display=$DISPLAY graphics=virtio-vga-gl cpus=$CPUS mem=$MEM adb_automation=$ENABLE_ADB_AUTOMATION"

DRIVE_PID=""
SELECT_PID=""
if [ "$ENABLE_ADB_AUTOMATION" = "1" ]; then
  if [ "$MODE" = uefi ]; then
    python3 - "$OUTDIR/serial.log" "$OUTDIR/monitor.sock" <<'PY' >"$OUTDIR/grub-select.log" 2>&1 &
import os, socket, sys, time
serial, mon = sys.argv[1], sys.argv[2]
def log(m): print(time.strftime('%H:%M:%S'), m, flush=True)
deadline = time.time() + 120
seen = False
while time.time() < deadline:
    try:
        d = open(serial, 'rb').read().decode('latin1', 'replace')
    except OSError:
        d = ''
    if 'highlighted entry will be executed automatically' in d or 'keys to select which entry' in d:
        seen = True
        break
    time.sleep(0.1)
if not seen:
    log('GRUB menu text not found in serial log')
    sys.exit(1)
log('GRUB menu seen; selecting Diagnostics -> ADB over the network')
while not os.path.exists(mon) and time.time() < deadline:
    time.sleep(0.1)
def send(cmd):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(5)
    s.connect(mon)
    try:
        s.recv(65536)
    except OSError:
        pass
    s.sendall((cmd + '\n').encode())
    time.sleep(0.2)
    try:
        s.recv(65536)
    except OSError:
        pass
    s.close()
for _ in range(5):
    send('sendkey down')
    time.sleep(0.25)
send('sendkey ret')
time.sleep(1.5)
send('sendkey down')
time.sleep(0.4)
send('sendkey ret')
time.sleep(1)
d = open(serial, 'rb').read().decode('latin1', 'replace')
log('ADB entry selected: %s' % ('ADB over the network' in d))
PY
    SELECT_PID=$!
  fi
  DRIVE_MAX_WAIT="${DRIVE_MAX_WAIT:-$((QTIME > 700 ? QTIME - 100 : QTIME))}"
  ( ADB_SERIAL="127.0.0.1:${ADB_PORT}" OUTDIR="$OUTDIR" DISPLAY="$DISPLAY" RES="$RES" \
      MONITOR_SOCK="$OUTDIR/monitor.sock" QMP_SOCK="$OUTDIR/qmp.sock" DRIVE_MAX_WAIT="$DRIVE_MAX_WAIT" ADB="$ADB" \
      python3 "$ROOT/scripts/qemu-desktop-drive.py" >"$OUTDIR/automation-driver.out" 2>&1
    echo "$?" > "$OUTDIR/automation.done" ) &
  DRIVE_PID=$!
fi

t=0; n=0; last_shot=0
while [ "$t" -lt "$QTIME" ]; do
  sleep 5 & SP=$!
  wait "$SP" 2>/dev/null
  t=$((t + 5))
  if ! kill -0 "$QPID" 2>/dev/null; then echo "[qemu-a17] qemu exited at t=${t}s"; break; fi
  if [ "$SHOT_EVERY" -gt 0 ] && [ $((t - last_shot)) -ge "$SHOT_EVERY" ]; then
    last_shot=$t
    n=$((n + 1))
    shot="$OUTDIR/screen-$(printf '%03d' "$n").ppm"
    if shoot "$shot"; then
      echo "[qemu-a17] capture $shot ok ($(stat -c %s "$shot" 2>/dev/null || echo 0) bytes)"
    else
      echo "[qemu-a17] capture $shot FAILED" >>"$OUTDIR/capture.log"
    fi
    sbytes=$(stat -c %s "$OUTDIR/serial.log" 2>/dev/null || echo 0)
    echo "[qemu-a17] t=${t}s shots=$n serial_bytes=$sbytes"
  fi
  if [ "$ENABLE_ADB_AUTOMATION" = "1" ] && [ -f "$OUTDIR/automation.done" ]; then
    echo "[qemu-a17] automation finished at t=${t}s"
    break
  fi
done

# Capture the final desktop frame after the automation finishes.
if kill -0 "$QPID" 2>/dev/null && [ "$ENABLE_ADB_AUTOMATION" = "1" ]; then
  sleep 1
  n=$((n + 1))
  shot="$OUTDIR/screen-$(printf '%03d' "$n").ppm"
  if shoot "$shot"; then
    echo "[qemu-a17] final capture $shot ok"
  else
    echo "$(date -u +%T) final capture failed" >>"$OUTDIR/capture.log"
  fi
fi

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
[ -n "${DRIVE_PID:-}" ] && kill "$DRIVE_PID" 2>/dev/null
[ -n "${SELECT_PID:-}" ] && kill "$SELECT_PID" 2>/dev/null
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
# 'WATCHDOG KILLING SYSTEM PROCESS' is also a static string literal in the
# loaded framework, so only the actual dynamic log text counts as a kill.
watchdog_kill_log = len(re.findall(rb'WATCHDOG KILLING SYSTEM PROCESS:\s*Blocked in handler', ram)) if ram else 0
watchdog_actual = counts['watchdog_blocked'] > 0 or watchdog_kill_log > 0
counts['watchdog_kill_log'] = watchdog_kill_log
if ram:
    lines.append(f'guest_ram_low_bytes={len(ram)}')
    lines.append('guest_ram_markers=' + ' '.join(f'{k}={v}' for k, v in counts.items()))
else:
    lines.append('guest_ram_low_bytes=0 (no RAM dump)')
with open(os.path.join(outdir, 'ram-markers.txt'), 'w') as f:
    for k, v in counts.items():
        f.write(f'{k} {v}\n')

# Save compact diagnostic evidence from guest RAM for the CI artifact.
if ram:
    try:
        ctx = []
        markers = [
            ('watchdog_blocked', b'Blocked in handler on main thread (main) for 70s'),
            ('watchdog_kill_literal', b'WATCHDOG KILLING SYSTEM PROCESS'),
            ('displaymanager_onBootPhase', b'DisplayManagerService.onBootPhase'),
            ('surfaceflinger_compose', b'Output::composeSurfaces'),
        ]
        for label, marker in markers:
            pos = 0
            for _ in range(4):
                i = ram.find(marker, pos)
                if i < 0:
                    break
                chunk_b = ram[max(0, i - 500):i + 700]
                chunk = ''.join(chr(c) if 32 <= c < 127 or c in (9, 10, 13) else '.' for c in chunk_b)
                ctx.append(f'--- {label} at {i} ---\n{chunk}')
                pos = i + len(marker)
        logpat = re.compile(rb'\d\d-\d\d \d\d:\d\d:\d\d\.\d{3}\s+\d+\s+\d+\s+[VDIWEF]\s+[^\x00\r\n]{1,500}')
        keys = [
            'watchdog', 'blocked in handler', 'surfaceflinger', 'displaymanager',
            'bootanim', 'boot completed', 'boot_completed', 'system_server',
            'fatal exception', 'drmhwc', 'minigbm', 'renderer', 'llvmpipe',
            'virgl', 'virtio', 'onbootphase', 'composesurfaces', 'windowmanager',
            'activitymanager', 'zygote', 'boot is finished', 'launcher',
        ]
        seen = set()
        loglines = []
        for m in logpat.finditer(ram):
            line = m.group(0).decode('latin1', 'replace')
            low = line.lower()
            if any(k in low for k in keys) and line not in seen:
                seen.add(line)
                loglines.append(line)
                if len(loglines) >= 600:
                    break
        ctx.append(f'--- logcat-like relevant lines ({len(loglines)}) ---')
        ctx.extend(loglines)
        open(os.path.join(outdir, 'ram-context.txt'), 'w').write('\n'.join(ctx) + '\n')
    except Exception as exc:
        open(os.path.join(outdir, 'ram-context.txt'), 'w').write(f'ram-context extraction failed: {exc}\n')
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
else:
    lines.append('latest_frame: none (no screenshots captured)')

ds = {}
ds_path = os.path.join(outdir, 'desktop-state.txt')
if os.path.exists(ds_path):
    for line in open(ds_path, errors='replace'):
        if '=' in line:
            k, v = line.rstrip('\n').split('=', 1)
            ds[k] = v
launcher_verified = ds.get('verified') == '1' and ds.get('launcher_verified') == '1'
lines.append('desktop_state: ' + ' '.join(f'{k}={ds.get(k, "")}' for k in (
    'adb_authorized', 'boot_completed', 'wizard_pages_clicked', 'launcher_activity',
    'device_provisioned', 'user_setup_complete_user10', 'settings_opened',
    'settings_activity', 'launcher_after_home', 'launcher_verified', 'verified', 'reason',
    'auth_method', 'auth_clicks_tried')))
if not ds:
    lines.append('desktop_state: missing (automation did not write desktop-state.txt)')

panic = 'Kernel panic' in serial or 'Attempted to kill init' in serial
watchdog = watchdog_actual
blocked_display = counts['displaymanager_blocked'] > 0 or counts['boot_display_call'] > 0
if panic:
    status = 'FAIL-KERNEL-PANIC'
elif watchdog:
    status = 'FAIL-DISPLAY-WATCHDOG'
elif launcher_verified and desktop_like:
    status = 'ANDROID-LAUNCHER-VERIFIED'
elif launcher_verified and not desktop_like:
    status = 'LAUNCHER-VERIFIED-WEAK-FRAME'
elif desktop_like:
    status = 'DESKTOP-UNVERIFIED'
elif not shots:
    status = 'INCONCLUSIVE'
elif counts['surfaceflinger_bootanim'] > 0:
    status = 'BOOT-ANIMATION-ONLY'
else:
    status = 'INCONCLUSIVE'
ok = status == 'ANDROID-LAUNCHER-VERIFIED'
lines.append(f'result: {status} (launcher_verified={launcher_verified}, desktop-like frame={desktop_like}, panic={panic}, watchdog_or_display_block={watchdog or blocked_display})')
txt = '\n'.join(lines) + '\n'
open(os.path.join(outdir, 'result.txt'), 'w').write(txt)
print(txt)
sys.exit(0 if ok else 1)
PY
exit $?
