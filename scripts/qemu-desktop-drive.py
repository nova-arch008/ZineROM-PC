#!/usr/bin/env python3
"""Drive the Android first-boot Setup Wizard in the QEMU diagnostic VM.

Diagnostic automation only. It connects to the guest over ADB (the GRUB
"Debug: ADB over the network (TCP 5555)" entry), approves the ADB key on the
QEMU window if needed, steps through the PC Setup Wizard with UI Automator
dumps, and checks that the real launcher is visible and that an app opens and
returns home. It writes desktop-state.txt; the QEMU script uses that evidence
to decide whether desktop verification passed. QEMU is never laptop evidence.

Environment:
  OUTDIR        output directory (default: out/qemu-stable)
  ADB_SERIAL    host ADB endpoint (default: 127.0.0.1:15555)
  ADB           adb binary (default: adb)
  RES           guest display size (default: 1280x800)
  DISPLAY       X display of the QEMU SDL window (for the ADB auth dialog)
  MONITOR_SOCK  QEMU monitor unix socket (keyboard fallback)
  QMP_SOCK      QEMU QMP unix socket (absolute tablet clicks)
  DRIVE_MAX_WAIT  seconds to wait for ADB/boot (default: 1200)
"""
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUTDIR = os.environ.get("OUTDIR", os.path.join(ROOT, "out", "qemu-stable"))
SERIAL = os.environ.get("ADB_SERIAL", "127.0.0.1:15555")
ADB = os.environ.get("ADB", "adb")
RES = os.environ.get("RES", "1280x800")
DISPLAY = os.environ.get("DISPLAY", "")
MONITOR = os.environ.get("MONITOR_SOCK", "")
QMP = os.environ.get("QMP_SOCK", "")
MAX_WAIT = int(os.environ.get("DRIVE_MAX_WAIT", "1200"))
GW, GH = [int(v) for v in RES.split("x")]

STATE = {
    "adb_authorized": 0,
    "boot_completed": "",
    "wizard_pages_clicked": 0,
    "launcher_activity": "",
    "device_provisioned": "",
    "user_setup_complete_user10": "",
    "user_setup_complete_user0": "",
    "settings_opened": 0,
    "settings_activity": "",
    "launcher_after_home": 0,
    "launcher_verified": 0,
    "verified": 0,
    "reason": "",
    "auth_method": "",
    "auth_clicks_tried": 0,
}


def log(msg):
    line = "%s %s" % (time.strftime("%H:%M:%S"), msg)
    print("[drive] " + line, flush=True)
    try:
        with open(os.path.join(OUTDIR, "automation.log"), "a") as f:
            f.write(line + "\n")
    except OSError:
        pass


def write_state():
    path = os.path.join(OUTDIR, "desktop-state.txt")
    with open(path + ".tmp", "w") as f:
        for k, v in STATE.items():
            f.write("%s=%s\n" % (k, v))
    os.replace(path + ".tmp", path)


class Result:
    def __init__(self, rc, out="", err=""):
        self.returncode = rc
        self.stdout = out
        self.stderr = err


def run(cmd, timeout=30, binary=False, env=None):
    try:
        p = subprocess.run(cmd, capture_output=True, timeout=timeout, env=env)
    except subprocess.TimeoutExpired:
        return Result(-9, b"" if binary else "", "timeout")
    except OSError as exc:
        return Result(-1, b"" if binary else "", str(exc))
    if binary:
        return Result(p.returncode, p.stdout, p.stderr.decode("utf-8", "replace"))
    return Result(p.returncode,
                  p.stdout.decode("utf-8", "replace"),
                  p.stderr.decode("utf-8", "replace"))


def adb(*args, timeout=30, binary=False):
    return run([ADB, "-s", SERIAL] + list(args), timeout=timeout, binary=binary)


def sh(cmd, timeout=30):
    return adb("shell", cmd, timeout=timeout)


def adb_state():
    r = run([ADB, "-s", SERIAL, "get-state"], timeout=15)
    out = r.stdout.strip()
    txt = (out + "\n" + r.stderr).lower()
    # On an unauthorized device adb get-state prints "error: device unauthorized."
    # plus a multi-line hint to stderr; the old code kept only the last line.
    if "unauthorized" in txt:
        return "unauthorized"
    if "offline" in txt:
        return "offline"
    if out == "device":
        return "device"
    if "not found" in txt or "no devices" in txt:
        return "none"
    return out or (r.stderr.strip().splitlines()[-1] if r.stderr.strip() else "")


def adb_connect():
    return run([ADB, "connect", SERIAL], timeout=15)


def adb_disconnect():
    return run([ADB, "disconnect", SERIAL], timeout=15)


def hmp(cmd, timeout=5):
    if not MONITOR or not os.path.exists(MONITOR):
        return False
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(timeout)
        s.connect(MONITOR)
        try:
            s.recv(65536)
        except OSError:
            pass
        s.sendall((cmd + "\n").encode())
        time.sleep(0.15)
        try:
            s.recv(65536)
        except OSError:
            pass
        s.close()
        return True
    except OSError as exc:
        log("monitor command failed: %s" % exc)
        return False


def sendkey(key):
    log("monitor sendkey %s" % key)
    return hmp("sendkey %s" % key)


def get_geom():
    """Return (x, y, w, h) of the QEMU SDL window on the Xvfb root."""
    if not DISPLAY or not shutil.which("xdotool"):
        return None
    for name in ("ZineROM PC Ultra Stable", "ZineROM", "QEMU"):
        r = run(["xdotool", "search", "--onlyvisible", "--name", name], timeout=10)
        for wid in r.stdout.split():
            g = run(["xdotool", "getwindowgeometry", "--shell", wid], timeout=10).stdout
            vals = {}
            for line in g.splitlines():
                if "=" in line:
                    k, v = line.split("=", 1)
                    vals[k.strip()] = v.strip()
            try:
                x, y = int(vals.get("X", 0)), int(vals.get("Y", 0))
                w, h = int(vals.get("WIDTH", 0)), int(vals.get("HEIGHT", 0))
            except ValueError:
                continue
            if w >= 640 and h >= 400:
                try:
                    open(os.path.join(OUTDIR, "window-geom.txt"), "w").write(
                        "%d %d %d %d\n" % (x, y, w, h))
                except OSError:
                    pass
                return x, y, w, h
    return None


def qmp_click(gx, gy):
    """Click absolute guest coordinates through QMP on the USB tablet."""
    if not QMP or not os.path.exists(QMP):
        return False
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(5)
        s.connect(QMP)
        try:
            s.recv(65536)
        except OSError:
            pass

        def send(obj):
            s.sendall((json.dumps(obj) + "\n").encode())
            time.sleep(0.08)
            try:
                s.recv(65536)
            except OSError:
                pass

        send({"execute": "qmp_capabilities"})
        xv = int(round(gx * 32767.0 / max(1, GW - 1)))
        yv = int(round(gy * 32767.0 / max(1, GH - 1)))
        send({"execute": "input-send-event", "arguments": {"events": [
            {"type": "abs", "data": {"axis": "x", "value": xv}},
            {"type": "abs", "data": {"axis": "y", "value": yv}}]}})
        time.sleep(0.2)
        send({"execute": "input-send-event", "arguments": {"events": [
            {"type": "btn", "data": {"down": True, "button": "left"}}]}})
        time.sleep(0.08)
        send({"execute": "input-send-event", "arguments": {"events": [
            {"type": "btn", "data": {"down": False, "button": "left"}}]}})
        s.close()
        log("QMP click guest=(%d,%d)" % (gx, gy))
        return True
    except Exception as exc:
        log("QMP click failed: %s" % exc)
        return False


def xclick(gx, gy):
    geom = get_geom()
    if not geom:
        log("cannot click (%d,%d): QEMU window geometry not found" % (gx, gy))
        return False
    x, y, w, h = geom
    rx = x + int(round(gx * w / float(GW)))
    ry = y + int(round(gy * h / float(GH)))
    log("xdotool click guest=(%d,%d) root=(%d,%d) geom=%s" % (gx, gy, rx, ry, geom))
    # Focus the SDL window first so the SDL mouse event is not dropped on Xvfb
    # (there is no window manager).
    sr = run(["xdotool", "search", "--onlyvisible", "--name", "ZineROM"], timeout=10)
    for wid in sr.stdout.split():
        run(["xdotool", "windowfocus", wid], timeout=10)
        break
    r = run(["xdotool", "mousemove", "--sync", str(rx), str(ry), "click", "1"], timeout=10)
    return r.returncode == 0


def save_xwd_png(name):
    if not DISPLAY or not shutil.which("xwd"):
        return
    xwd = os.path.join(OUTDIR, name + ".xwd")
    png = os.path.join(OUTDIR, name + ".png")
    r = run(["xwd", "-display", DISPLAY, "-root", "-silent", "-out", xwd], timeout=15)
    if r.returncode != 0 or not os.path.exists(xwd):
        return
    conv = os.path.join(ROOT, "scripts", "xwd2png.py")
    if os.path.exists(conv):
        cmd = [sys.executable, conv, xwd, png]
        geom = get_geom()
        if geom:
            cmd += [str(v) for v in geom]
        c = run(cmd, timeout=30)
        if c.returncode == 0:
            try:
                os.remove(xwd)
            except OSError:
                pass


AUTH_CLICKS = [
    (868, 463), (869, 465), (866, 462), (872, 463), (868, 470),
    (856, 463), (880, 463), (800, 463), (840, 463), (900, 463),
    (868, 455), (868, 475), (868, 450), (868, 480), (760, 463),
    (960, 463), (856, 514), (880, 514), (830, 514), (900, 520),
    (856, 540), (856, 485), (920, 540), (800, 540), (780, 514),
    (940, 514), (720, 520), (1000, 530), (660, 520), (1040, 540),
    (600, 540), (1100, 560), (560, 560), (1160, 580), (860, 560),
    (860, 450), (760, 480), (960, 480), (860, 580), (700, 560),
    (860, 610), (860, 400), (520, 520), (1180, 600),
]


KEY_TRIES = [
    ("ret",), ("tab", "ret"), ("shift-tab", "ret"),
    ("tab", "tab", "ret"), ("shift-tab", "shift-tab", "ret"),
    ("right", "ret"), ("left", "ret"), ("down", "ret"), ("up", "ret"),
    ("tab", "tab", "tab", "ret"),
    ("shift-tab", "shift-tab", "shift-tab", "ret"),
    ("tab", "tab", "tab", "tab", "ret"),
]


def authorize(deadline):
    run([ADB, "start-server"], timeout=60)
    log("waiting for ADB at %s (boot may take several minutes under TCG)" % SERIAL)
    saved_shot = False
    next_connect_log = 0
    key_idx = 0
    click_idx = 0
    passes = 0

    def approve_by_click(i):
        gx, gy = AUTH_CLICKS[i]
        if get_geom() is None:
            time.sleep(1)
        STATE["auth_clicks_tried"] = i + 1
        write_state()
        if not qmp_click(gx, gy):
            xclick(gx, gy)
        time.sleep(1.5)
        if adb_state() == "device":
            STATE["adb_authorized"] = 1
            STATE["auth_method"] = "click:%d,%d" % (gx, gy)
            write_state()
            log("ADB approved by click at %d,%d" % (gx, gy))
            return True
        # Keep the transport connected; disconnecting can reset the dialog.
        return False

    def approve_by_keys(i):
        seq = KEY_TRIES[i]
        log("auth keyboard try %s" % "+".join(seq))
        for key in seq:
            sendkey(key)
            time.sleep(0.8)
        time.sleep(2.0)
        if adb_state() == "device":
            STATE["adb_authorized"] = 1
            STATE["auth_method"] = "keyboard:" + "+".join(seq)
            write_state()
            log("ADB approved by keyboard (%s)" % "+".join(seq))
            return True
        # Do not disconnect here: dropping the transport can reset dialog focus.
        return False

    while time.time() < deadline:
        adb_connect()
        st = adb_state()
        if time.time() >= next_connect_log:
            log("adb state=%r" % st)
            next_connect_log = time.time() + 30
        if st == "device":
            STATE["adb_authorized"] = 1
            if not STATE["auth_method"]:
                STATE["auth_method"] = "keyboard-or-ui"
            write_state()
            log("ADB authorized")
            return True
        if st == "unauthorized":
            if not saved_shot:
                save_xwd_png("adb-auth")
                log("ADB is unauthorized: saved adb-auth.png; approving on screen")
                saved_shot = True
            # Try the exact Allow-button click first: keyboard focus on the
            # dialog is unpredictable and some keys can cancel the dialog.
            if click_idx < len(AUTH_CLICKS):
                if approve_by_click(click_idx):
                    return True
                click_idx += 1
            elif key_idx < len(KEY_TRIES):
                if approve_by_keys(key_idx):
                    return True
                key_idx += 1
            else:
                passes += 1
                if passes == 1:
                    log("auth attempts exhausted one pass; retrying with screenshots")
                    save_xwd_png("adb-auth-2")
                if passes >= 4:
                    log("auth still unauthorized after %d passes; waiting" % passes)
                    time.sleep(15)
                    passes = 0
                key_idx = 0
                click_idx = 0
                save_xwd_png("adb-auth-pass")
                adb_disconnect()
                time.sleep(0.5)
                adb_connect()
                time.sleep(1)
            time.sleep(0.3)
        else:
            time.sleep(5)
    log("ADB authorization failed within timeout (state=%r)" % adb_state())
    return False


def current_activity(save=False):
    out1 = sh("dumpsys activity activities | grep -E 'topResumedActivity|mResumedActivity' | tail -n 3", timeout=30)
    out2 = sh("dumpsys window | grep -E 'mCurrentFocus|mFocusedApp' | tail -n 3", timeout=30)
    if save:
        try:
            with open(os.path.join(OUTDIR, "activity-current.txt"), "w") as f:
                f.write("--- activity ---\n" + out1.stdout + "\n--- window ---\n" + out2.stdout + "\n")
        except OSError:
            pass
    pats = [
        r"topResumedActivity=.*? ([A-Za-z][\w.]*/[A-Za-z0-9_.$]+)",
        r"mResumedActivity=.*? ([A-Za-z][\w.]*/[A-Za-z0-9_.$]+)",
        r"mCurrentFocus=.*? u\d+ ([A-Za-z][\w.]*/[A-Za-z0-9_.$]+)",
        r"mFocusedApp=.*? ([A-Za-z][\w.]*/[A-Za-z0-9_.$]+)",
        r"([A-Za-z][\w.]*/[A-Za-z0-9_.$]+)",
    ]
    for txt in (out1.stdout, out2.stdout):
        for pat in pats:
            m = re.findall(pat, txt)
            if m:
                return m[-1]
    return ""


def bounds_of(node):
    m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.get("bounds", ""))
    if not m:
        return None
    return tuple(int(v) for v in m.groups())


def dump_ui(idx):
    xml = ""
    for attempt in range(2):
        sh("uiautomator dump /data/local/tmp/ui.xml", timeout=60)
        r = adb("exec-out", "cat", "/data/local/tmp/ui.xml", timeout=30)
        if r.stdout and "<hierarchy" in r.stdout:
            xml = r.stdout
            break
        log("uiautomator dump attempt %d failed: %s" % (attempt + 1, (r.stderr or r.stdout).strip()[:200]))
        time.sleep(2)
    if not xml:
        return None, ""
    path = os.path.join(OUTDIR, "automation-ui-%02d.xml" % idx)
    try:
        open(path, "w").write(xml)
    except OSError:
        pass
    return xml, path


def parse_ui(xml):
    nodes = []
    if not xml:
        return nodes
    try:
        root = ET.fromstring(xml)
    except ET.ParseError as exc:
        log("UI XML parse error: %s" % exc)
        return nodes
    for n in root.iter("node"):
        b = bounds_of(n)
        label = (n.get("text") or n.get("content-desc") or "").strip()
        nodes.append({
            "label": label,
            "class": n.get("class", ""),
            "clickable": n.get("clickable") == "true",
            "enabled": n.get("enabled") != "false",
            "bounds": b,
            "selected": n.get("selected") == "true",
        })
    return nodes


def node_center(node):
    b = node["bounds"]
    return ((b[0] + b[2]) // 2, (b[1] + b[3]) // 2)


def click_label(nodes, names):
    clickable = [n for n in nodes if n["clickable"] and n["enabled"] and n["bounds"]]
    for name in names:
        for n in clickable:
            lab = n["label"].strip().rstrip(".").lower()
            if lab == name:
                x, y = node_center(n)
                log("tap dialog button %r at (%d,%d)" % (n["label"], x, y))
                sh("input tap %d %d" % (x, y), timeout=20)
                return True
    return False


def handle_system_dialogs():
    """Dismiss System UI ANR dialogs (slow TCG emulation) if present."""
    sh("uiautomator dump /data/local/tmp/ui.xml", timeout=60)
    r = adb("exec-out", "cat", "/data/local/tmp/ui.xml", timeout=30)
    xml = r.stdout
    if not xml or "<hierarchy" not in xml:
        return False
    nodes = parse_ui(xml)
    low = " ".join(n["label"] for n in nodes if n["label"]).lower()
    keys = ("isn't responding", "is not responding", "keeps stopping", "has stopped")
    if not any(k in low for k in keys):
        return False
    if "responding" in low:
        names = ["wait", "close app", "ok"]
    elif "stopping" in low or "has stopped" in low:
        names = ["close app", "ok"]
    else:
        names = ["ok", "wait"]
    if click_label(nodes, names):
        time.sleep(2)
        return True
    return False


def dismiss_usb_debugging():
    """Close the Allow USB debugging? activity after ADB is authorized."""
    log("tapping Allow on USB debugging dialog at (868,463)")
    sh("input tap 868 463", timeout=20)
    time.sleep(2)
    act = current_activity()
    if act and "UsbDebuggingActivity" in act:
        log("USB debugging dialog still open; sending BACK")
        sh("input keyevent 4", timeout=20)
        time.sleep(2)
    return True


def choose_target(nodes):
    clickable = [n for n in nodes if n["clickable"] and n["enabled"] and n["bounds"]]
    labels = []
    for n in clickable:
        lab = n["label"]
        if lab:
            labels.append(lab)
    log("clickable labels: " + " | ".join(labels[:30]))

    def find_label(pattern):
        rx = re.compile(pattern, re.I)
        for n in clickable:
            lab = n["label"].strip().rstrip(".")
            if lab and rx.match(lab):
                return n
        return None

    for pat in (
        r"^finish$", r"^start$", r"^next$", r"^continue$", r"^done$",
        r"^skip$", r"^not now$", r"^no thanks$", r"^set up later$",
        r"^set up now$", r"^turn on$", r"^accept(?: & continue)?$",
        r"^agree$", r"^i agree$", r"^allow$", r"^ok$", r"^got it$",
        r"^set up$", r"^start setup$",
    ):
        n = find_label(pat)
        if n:
            return n, "label:" + n["label"]

    footer = []
    for n in clickable:
        cx, cy = node_center(n)
        if cy > GH * 0.80 and n["label"].lower() not in ("back", "cancel", "restart now"):
            footer.append(n)
    if footer:
        footer.sort(key=lambda n: (node_center(n)[1], node_center(n)[0]), reverse=True)
        return footer[0], "footer:" + footer[0]["label"]

    usable = [n for n in clickable if n["label"].lower() not in ("back", "cancel", "restart now")]
    if usable:
        usable.sort(key=lambda n: (node_center(n)[1], node_center(n)[0]), reverse=True)
        return usable[0], "bottom-right:" + usable[0]["label"]
    return None, ""


def maybe_set_name(nodes, texts):
    if "your name" not in texts.lower():
        return False
    edits = [n for n in nodes if "EditText" in n["class"] and n["bounds"]]
    if not edits:
        return False
    e = edits[0]
    if e["label"]:
        return False
    x, y = node_center(e)
    log("name page: entering ZineROM")
    sh("input tap %d %d" % (x, y), timeout=20)
    time.sleep(1)
    sh("input text ZineROM", timeout=20)
    time.sleep(1)
    return True


def screencap(name):
    r = adb("exec-out", "screencap", "-p", timeout=60, binary=True)
    if r.returncode == 0 and r.stdout.startswith(b"\x89PNG"):
        path = os.path.join(OUTDIR, name)
        with open(path, "wb") as f:
            f.write(r.stdout)
        log("saved %s (%d bytes)" % (path, len(r.stdout)))
        return True
    log("screencap %s failed: %s" % (name, (r.stderr or "").strip()[:200]))
    return False


def drive_wizard(deadline):
    last_fp = None
    same_count = 0
    for i in range(60):
        if time.time() > deadline:
            log("wizard loop deadline reached")
            break
        act = current_activity(save=True)
        log("wizard iteration %d: activity=%s" % (i, act))
        if act and "launcher" in act.lower() and "setupwizard" not in act.lower():
            log("launcher is in the foreground")
            return True
        xml, path = dump_ui(i)
        if not xml:
            log("no UI dump; tapping footer fallback")
            sh("input tap %d %d" % (GW - 100, GH - 60), timeout=20)
            time.sleep(6)
            continue
        nodes = parse_ui(xml)
        texts = " ".join(n["label"] for n in nodes if n["label"])
        low_texts = texts.lower()
        if ("isn't responding" in low_texts or "is not responding" in low_texts or
                "keeps stopping" in low_texts or "has stopped" in low_texts):
            if click_label(nodes, ("wait", "close app", "ok")):
                time.sleep(3)
                continue
        title = texts[:600].replace("\n", " ")
        step = re.search(r"Step\s+\d+\s+of\s+\d+", texts)
        log("ui[%d]: %s | title: %s" % (i, step.group(0) if step else "no-step-label", title))
        fp = (step.group(0) if step else "") + "|" + "|".join(n["label"] for n in nodes if n["label"])[:4000]
        if fp == last_fp:
            same_count += 1
        else:
            same_count = 0
        last_fp = fp
        if maybe_set_name(nodes, texts):
            continue
        target, how = choose_target(nodes)
        if target:
            x, y = node_center(target)
            log("tap %s (%d,%d) via %s" % (target["label"], x, y, how))
            sh("input tap %d %d" % (x, y), timeout=20)
        else:
            x, y = GW - 100, GH - 60
            log("no clickable target; tapping fallback footer (%d,%d)" % (x, y))
            sh("input tap %d %d" % (x, y), timeout=20)
        if same_count >= 2:
            log("UI did not change after taps; sending TAB + ENTER")
            sh("input keyevent 61", timeout=20)
            time.sleep(0.5)
            sh("input keyevent 66", timeout=20)
            same_count = 0
        STATE["wizard_pages_clicked"] += 1
        write_state()
        t0 = time.time()
        while time.time() - t0 < 25:
            time.sleep(4)
            act = current_activity()
            if act and "launcher" in act.lower() and "setupwizard" not in act.lower():
                log("launcher is in the foreground after tap")
                return True
    return False


def settings_get(scope, key, user=None):
    cmd = "settings "
    if user is not None:
        cmd += "--user %d " % user
    cmd += "get %s %s" % (scope, key)
    return sh(cmd, timeout=20).stdout.strip()


def main():
    os.makedirs(OUTDIR, exist_ok=True)
    for name in ("automation.log", "desktop-state.txt", "activity-current.txt"):
        try:
            os.remove(os.path.join(OUTDIR, name))
        except OSError:
            pass
    write_state()
    deadline = time.time() + MAX_WAIT
    log("driver start serial=%s res=%s display=%s monitor=%s qmp=%s" % (SERIAL, RES, DISPLAY, bool(MONITOR), bool(QMP)))
    if not authorize(deadline):
        STATE["reason"] = "adb_not_authorized"
        write_state()
        return 1
    log("adb shell id: " + sh("id").stdout.strip())
    log("adb shell wm size: " + sh("wm size").stdout.strip())
    STATE["boot_completed"] = sh("getprop sys.boot_completed").stdout.strip()
    write_state()
    for key in ("window_animation_scale", "transition_animation_scale", "animator_duration_scale"):
        sh("settings put global %s 0" % key, timeout=20)
    log("animations disabled for TCG diagnostic")

    act = ""
    usb_dismissals = 0
    while time.time() < deadline:
        act = current_activity()
        if act and "UsbDebuggingActivity" in act and usb_dismissals < 6:
            usb_dismissals += 1
            log("USB debugging approval dialog is still open; dismissing (try %d)" % usb_dismissals)
            dismiss_usb_debugging()
            continue
        if handle_system_dialogs():
            continue
        bc = sh("getprop sys.boot_completed", timeout=15).stdout.strip()
        if STATE["boot_completed"] != bc:
            STATE["boot_completed"] = bc
            write_state()
        if act:
            log("waiting boot: activity=%s boot_completed=%s" % (act, bc))
        if act and ("setupwizard" in act or "launcher" in act.lower()):
            break
        time.sleep(8)
    log("boot activity now: %s (boot_completed=%s)" % (act, STATE["boot_completed"]))

    if act and "setupwizard" in act:
        drive_wizard(deadline)
    elif act and "launcher" in act.lower():
        log("launcher already in the foreground")
        prov = settings_get("global", "device_provisioned")
        if prov != "1":
            log("launcher foreground but device_provisioned=%r; opening upstream PC Setup Wizard" % prov)
            r = sh("am start -n org.lineageos.setupwizard/org.lineageos.setupwizard.pc.PcSetupActivity", timeout=30)
            log("am start wizard: %s %s" % (r.stdout.strip(), r.stderr.strip()))
            time.sleep(5)
            act2 = current_activity()
            log("activity after starting setup wizard: %s" % act2)
            if act2 and "setupwizard" in act2:
                drive_wizard(deadline)
    else:
        log("setup wizard/launcher not observed; activity=%s" % act)

    for _ in range(10):
        handle_system_dialogs()
        act = current_activity(save=True)
        if act and "launcher" in act.lower() and "setupwizard" not in act.lower():
            break
        time.sleep(4)

    STATE["launcher_activity"] = act
    STATE["device_provisioned"] = settings_get("global", "device_provisioned")
    STATE["user_setup_complete_user10"] = settings_get("secure", "user_setup_complete", user=10)
    STATE["user_setup_complete_user0"] = settings_get("secure", "user_setup_complete", user=0)
    log("activity=%s device_provisioned=%s setup_complete(user10)=%s setup_complete(user0)=%s" % (
        act, STATE["device_provisioned"], STATE["user_setup_complete_user10"], STATE["user_setup_complete_user0"]))
    write_state()

    launcher_ok = bool(act) and "launcher" in act.lower() and "setupwizard" not in act.lower()
    provision_ok = (STATE["device_provisioned"] == "1" and
                    (STATE["user_setup_complete_user10"] == "1" or
                     STATE["user_setup_complete_user0"] == "1"))
    if not launcher_ok or not provision_ok:
        STATE["reason"] = "launcher_not_foreground_or_setup_incomplete"
        write_state()
        log("desktop verification failed: launcher=%r provisioned=%r setup10=%r setup0=%r" % (
            launcher_ok, STATE["device_provisioned"],
            STATE["user_setup_complete_user10"], STATE["user_setup_complete_user0"]))
        screencap("adb-last.png")
        return 1

    STATE["launcher_verified"] = 1
    write_state()
    screencap("adb-launcher.png")

    log("opening Settings to check that the desktop runs an app")
    r = sh("am start -a android.settings.SETTINGS", timeout=30)
    log("am start settings: %s %s" % (r.stdout.strip(), r.stderr.strip()))
    t0 = time.time()
    sact = ""
    settings_seen = False
    while time.time() - t0 < 45:
        time.sleep(4)
        # The PC Settings app opens in its own desktop window; the launcher
        # activity can stay topResumed, so check Settings windows/activities
        # instead of only the foreground activity name.
        win = sh("dumpsys window windows | grep -i 'com.android.settings' | head -n 5", timeout=20).stdout.strip()
        actg = sh("dumpsys activity activities | grep -i 'com.android.settings' | head -n 5", timeout=20).stdout.strip()
        if win or actg:
            settings_seen = True
            sact = (win.splitlines()[0] if win else actg.splitlines()[0]).strip()
            try:
                open(os.path.join(OUTDIR, "settings-window.txt"), "w").write(
                    "--- windows ---\n" + win + "\n--- activities ---\n" + actg + "\n")
            except OSError:
                pass
            break
    if not settings_seen:
        xml, _ = dump_ui(90)
        if xml:
            nodes = parse_ui(xml)
            ui_text = " ".join(n["label"] for n in nodes if n["label"]).lower()
            if "search settings" in ui_text or "network & internet" in ui_text:
                settings_seen = True
                sact = "com.android.settings (ui dump)"
    STATE["settings_activity"] = sact
    STATE["settings_opened"] = 1 if settings_seen else 0
    write_state()
    log("settings opened=%s detail=%s" % (settings_seen, sact))
    screencap("adb-settings.png")

    log("returning home")
    sh("input keyevent 3", timeout=20)
    t0 = time.time()
    hact = ""
    while time.time() - t0 < 30:
        time.sleep(3)
        hact = current_activity()
        if hact and "launcher" in hact.lower() and "setupwizard" not in hact.lower():
            break
    STATE["launcher_after_home"] = 1 if (hact and "launcher" in hact.lower() and "setupwizard" not in hact.lower()) else 0
    STATE["launcher_activity"] = hact or act
    log("activity after home=%s" % hact)
    screencap("adb-launcher-home.png")
    if STATE["settings_opened"] and STATE["launcher_after_home"]:
        STATE["verified"] = 1
        STATE["reason"] = "launcher_visible_and_settings_opened"
        log("DESKTOP VERIFIED (QEMU diagnostic only): launcher foreground, Settings opened, home works")
        write_state()
        return 0
    STATE["reason"] = "app_open_or_home_failed"
    write_state()
    log("desktop verification failed: settings_opened=%s launcher_after_home=%s" % (
        STATE["settings_opened"], STATE["launcher_after_home"]))
    return 1


if __name__ == "__main__":
    sys.exit(main())
