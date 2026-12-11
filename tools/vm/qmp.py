"""Drive the running TempleOS VM over QMP: type, click, swap CDs, shoot.

    qmp.py type 'Dir;\\n'          type text (\\n is Enter)
    qmp.py key esc                 press one key or chord, e.g. ctrl-s
    qmp.py move DX DY              relative mouse move (PS/2 has no absolute)
    qmp.py home                    (in the shell) pin the mouse to the centre
    qmp.py point X Y               put the mouse on screen pixel X,Y
    qmp.py click [left|right]      press and release a mouse button
    qmp.py shot build/shot.png     save a screenshot
    qmp.py wait [SECONDS]          wait until the screen stops changing
    qmp.py hmp 'savevm ready'      any human monitor command
    qmp.py boot                    reset, pick drive C, skip the tour
    qmp.py push                    (re)mount the transfer disk, copy the notebook to ~/
"""

import json
import socket
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOCKET = ROOT / "vm" / "qmp.sock"
TRANSFER = "E"
TARGET = "~/HolyNotebook.DD"
KEY_DELAY = 0.01
# TempleOS moves its pointer exactly half a pixel per PS/2 unit.
MOUSE_SCALE = 0.5
HOME = [320, 240]
MOUSE_STATE = ROOT / "vm" / "mouse.json"

SHIFTED = {
    "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6", "&": "7",
    "*": "8", "(": "9", ")": "0", "_": "minus", "+": "equal", "{": "bracket_left",
    "}": "bracket_right", "|": "backslash", ":": "semicolon", '"': "apostrophe",
    "<": "comma", ">": "dot", "?": "slash", "~": "grave_accent",
}
PLAIN = {
    " ": "spc", "\n": "ret", "\t": "tab", "-": "minus", "=": "equal",
    "[": "bracket_left", "]": "bracket_right", "\\": "backslash", ";": "semicolon",
    "'": "apostrophe", ",": "comma", ".": "dot", "/": "slash", "`": "grave_accent",
}


class Qmp:
    def __init__(self, path: Path = SOCKET):
        self.sock = socket.socket(socket.AF_UNIX)
        self.sock.connect(str(path))
        self.file = self.sock.makefile("rw")
        self._read()
        self.run("qmp_capabilities")

    def _read(self) -> dict:
        while True:
            msg = json.loads(self.file.readline())
            if "event" not in msg:
                return msg

    def run(self, command: str, **arguments) -> object:
        self.file.write(json.dumps({"execute": command, "arguments": arguments}) + "\n")
        self.file.flush()
        reply = self._read()
        if "error" in reply:
            raise SystemExit(f"{command}: {reply['error']['desc']}")
        return reply.get("return")

    def hmp(self, line: str) -> str:
        return self.run("human-monitor-command", **{"command-line": line})

    def chord(self, *qcodes: str) -> None:
        self.run("send-key", keys=[{"type": "qcode", "data": q} for q in qcodes])
        time.sleep(KEY_DELAY)

    def type(self, text: str) -> None:
        for ch in text:
            if ch in PLAIN:
                self.chord(PLAIN[ch])
            elif ch in SHIFTED:
                self.chord("shift", SHIFTED[ch])
            elif ch.isupper():
                self.chord("shift", ch.lower())
            elif ch.isascii() and ch.isalnum():
                self.chord(ch)
            else:
                raise SystemExit(f"cannot type {ch!r}")

    def move(self, dx: int, dy: int) -> None:
        self.run(
            "input-send-event",
            events=[
                {"type": "rel", "data": {"axis": "x", "value": dx}},
                {"type": "rel", "data": {"axis": "y", "value": dy}},
            ],
        )

    def home(self) -> None:
        """Pin the pointer to the screen centre from the TempleOS shell.
        Relative moves are exact after this, unlike slamming into a
        corner: TempleOS re-anchors on an 8 px grid at the edges."""
        self.type(f"MsSet({HOME[0]},{HOME[1]});\n")
        MOUSE_STATE.write_text(json.dumps(HOME))

    def point(self, x: int, y: int, seconds: float = 0.0) -> None:
        """Move the pointer to pixel x,y; with seconds > 0 it glides there
        along an eased path, which is what a recording wants."""
        if not MOUSE_STATE.exists():
            raise SystemExit("pointer position unknown: run 'qmp.py home' in the shell first")
        cx, cy = json.loads(MOUSE_STATE.read_text())
        steps = max(1, int(seconds * 60))
        done_x = done_y = 0
        total_x, total_y = round((x - cx) / MOUSE_SCALE), round((y - cy) / MOUSE_SCALE)
        for i in range(1, steps + 1):
            t = i / steps
            ease = t * t * (3 - 2 * t)
            want_x, want_y = round(total_x * ease), round(total_y * ease)
            dx, dy = want_x - done_x, want_y - done_y
            while dx or dy:
                sx, sy = max(-100, min(100, dx)), max(-100, min(100, dy))
                self.move(sx, sy)
                dx, dy = dx - sx, dy - sy
                done_x, done_y = done_x + sx, done_y + sy
            time.sleep(seconds / steps if seconds else 0.02)
        MOUSE_STATE.write_text(json.dumps([x, y]))

    def click(self, button: str = "left") -> None:
        for down in (True, False):
            self.run("input-send-event", events=[{"type": "btn", "data": {"down": down, "button": button}}])
            time.sleep(0.05)

    def boot(self) -> None:
        """Reset, pick drive C in the boot loader, decline the tour."""
        self.hmp("system_reset")
        time.sleep(3)
        self.type("1")
        self.wait(120)
        self.type("n")
        self.wait(30)

    def push(self) -> None:
        """(In the shell) copy the notebook from the transfer disk to ~/.
        The host rewrote the image underneath. TempleOS caches disk blocks
        and keeps a FAT block per drive, so drop both and mount afresh.
        The transfer disk is the slave on the primary IDE channel."""
        drv = f"Let2Drv('{TRANSFER}',FALSE)"
        self.type(
            f"if ({drv}) {{DskCacheInvalidate({drv});Unmount('{TRANSFER}');}}"
            "ATAMount('C',BDT_ATA,0x1F0,0x3F4,1);"
            f"DskCacheInvalidate({drv});"
            f'Copy("{TRANSFER}:/HN.DD","{TARGET}");\n'
        )

    def shot(self, path: str) -> None:
        self.run("screendump", filename=str(Path(path).resolve()), format="png")

    def pixels(self) -> bytes:
        """Raw screen without the top bar, whose clock ticks every second."""
        path = ROOT / "build" / "wait.ppm"
        self.run("screendump", filename=str(path))
        data = path.read_bytes()
        width = int(data.split(b"\n")[1].split()[0])
        body = data[data.index(b"\n255\n") + 5 :]
        return body[width * 3 * 16 :]

    def wait(self, timeout: float = 60.0, interval: float = 1.0) -> bool:
        """Returns once two consecutive frames nearly match (a blinking
        cursor is allowed), False on timeout."""
        deadline = time.monotonic() + timeout
        last = self.pixels()
        while time.monotonic() < deadline:
            time.sleep(interval)
            now = self.pixels()
            changed = sum(a != b for a, b in zip(now[::3], last[::3]))
            if changed < 400:
                return True
            last = now
        return False


def main() -> None:
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    cmd, args = sys.argv[1], sys.argv[2:]
    vm = Qmp()
    if cmd == "type":
        vm.type(args[0].encode().decode("unicode_escape"))
    elif cmd == "key":
        vm.chord(*args[0].split("-"))
    elif cmd == "move":
        vm.move(int(args[0]), int(args[1]))
    elif cmd == "home":
        vm.home()
    elif cmd == "point":
        vm.point(int(args[0]), int(args[1]))
    elif cmd == "click":
        vm.click(*args)
    elif cmd == "shot":
        vm.shot(args[0])
    elif cmd == "wait":
        if not vm.wait(float(args[0]) if args else 60.0):
            raise SystemExit("screen still changing")
    elif cmd == "hmp":
        print(vm.hmp(args[0]), end="")
    elif cmd == "boot":
        vm.boot()
    elif cmd == "push":
        vm.push()
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
