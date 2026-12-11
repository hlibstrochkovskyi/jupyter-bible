"""Drive the running TempleOS VM over QMP: type, click, swap CDs, shoot.

    qmp.py type 'Dir;\\n'          type text (\\n is Enter)
    qmp.py key esc                 press one key or chord, e.g. ctrl-s
    qmp.py move DX DY              relative mouse move (PS/2 has no absolute)
    qmp.py click [left|right]      press and release a mouse button
    qmp.py cd vm/transfer.iso      swap the CD in the drive
    qmp.py shot build/shot.png     save a screenshot
    qmp.py hmp 'savevm ready'      any human monitor command
    qmp.py push                    swap CD and copy the notebook to ~/
"""

import json
import socket
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOCKET = ROOT / "vm" / "qmp.sock"
CD_DRIVE = "ide1-cd0"
CD_LETTER = "T"
TARGET = "~/HolyNotebook.HC"
KEY_DELAY = 0.02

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

    def click(self, button: str = "left") -> None:
        for down in (True, False):
            self.run("input-send-event", events=[{"type": "btn", "data": {"down": down, "button": button}}])
            time.sleep(0.05)

    def change_cd(self, image: str) -> None:
        self.hmp(f"change {CD_DRIVE} {Path(image).resolve()}")

    def shot(self, path: str) -> None:
        self.run("screendump", filename=str(Path(path).resolve()), format="png")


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
    elif cmd == "click":
        vm.click(*args)
    elif cmd == "cd":
        vm.change_cd(args[0])
    elif cmd == "shot":
        vm.shot(args[0])
    elif cmd == "hmp":
        print(vm.hmp(args[0]), end="")
    elif cmd == "push":
        vm.change_cd(str(ROOT / "vm" / "transfer.iso"))
        time.sleep(0.5)
        vm.type(f'DskChg(\'{CD_LETTER}\');Copy("{CD_LETTER}:/HN.HC","{TARGET}");\n')
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
