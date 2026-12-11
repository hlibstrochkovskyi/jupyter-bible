"""Play the demo scene in the VM and record it to build/demo.mp4.

    demo.py            reboot the VM, copy a fresh notebook in, record

Scene, under 20 seconds: a plain shell, a text file opens in the editor,
one click picks the spiral task, one click trains a network inside the
file, SAVE bakes the result in, the file is closed and opened again.

The scene waits on the notebook itself, not on a clock: the kernel is
loaded before recording, it reports where hn_running and hn_saves live,
and the script reads them straight out of guest memory.
"""

import subprocess
import sys
import time
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "vm"))
sys.path.insert(0, str(ROOT / "tools" / "demo"))

from qmp import Qmp  # noqa: E402
from record import Monitor, Recorder, render  # noqa: E402

OUT = ROOT / "build" / "demo.mp4"
RAW = ROOT / "build" / "demo-raw.mkv"
TRANSFER_IMAGE = ROOT / "vm" / "transfer.img"
BOX = ROOT / "tools" / "vm" / "box.sh"
OPEN = 'Ed("HolyNotebook.DD");'

# Screen pixels of the buttons in the maximised editor.
SPIRALS = (315, 51)
TRAIN = (72, 91)
SAVE = (366, 91)


@dataclass
class Guest:
    frame: int  # gr.dc2->body, the composed screen
    running: int  # &hn_running, Bool
    saves: int  # &hn_saves, I64


def prepare(vm: Qmp) -> Guest:
    """Fresh notebook in ~/, kernel loaded, clean full-screen shell,
    pointer pinned. Always reboots: whatever was open before would
    swallow the typing."""
    vm.boot()
    subprocess.run([str(ROOT / "tools" / "vm" / "pack.sh")], check=True, stdout=subprocess.DEVNULL)
    vm.push()
    vm.wait(20)
    vm.type('Adam("#include \\"~/HolyNotebook.DD\\";");\n')
    vm.wait(20)
    guest = addresses(vm)
    vm.home()
    vm.wait(5)
    vm.type("AutoComplete(OFF);WinMax;DocClear;\n")
    vm.wait(10)
    return guest


def addresses(vm: Qmp) -> Guest:
    """TempleOS writes the addresses onto the transfer disk (mounted as
    E: by push), the host reads them back with mtools."""
    vm.type(
        'FileWrite("E:/ADDR.TXT",MStrPrint("%X %X %X ",'
        "gr.dc2->body,&hn_running,&hn_saves),64);\n"
    )
    vm.wait(10)
    raw = subprocess.run(
        [str(BOX), "mtype", "-i", f"{TRANSFER_IMAGE}@@1M", "::/ADDR.TXT"],
        check=True, capture_output=True,
    ).stdout
    text = raw.split(b"\0")[0].decode()
    frame, running, saves = (int(word, 16) for word in text.split())
    return Guest(frame, running, saves)


def until(check, timeout: float) -> None:
    deadline = time.monotonic() + timeout
    while not check():
        if time.monotonic() > deadline:
            raise SystemExit("the notebook did not get there in time")
        time.sleep(0.05)


def press(vm: Qmp, target: tuple[int, int]) -> None:
    vm.point(*target, seconds=0.6)
    time.sleep(0.25)
    vm.click()


def scene(vm: Qmp, guest: Guest, monitor: Monitor) -> None:
    time.sleep(0.4)
    vm.type(OPEN)
    time.sleep(0.25)
    vm.type("\n")
    time.sleep(0.8)
    press(vm, SPIRALS)
    time.sleep(0.5)
    press(vm, TRAIN)
    until(lambda: monitor.peek(guest.running, "b"), 5)
    until(lambda: not monitor.peek(guest.running, "b"), 30)
    time.sleep(0.4)
    saves = monitor.peek(guest.saves)
    press(vm, SAVE)
    until(lambda: monitor.peek(guest.saves) > saves, 10)
    time.sleep(0.6)
    vm.chord("shift", "esc")
    time.sleep(0.4)
    vm.type(OPEN + "\n")
    time.sleep(1.8)


def main() -> None:
    vm = Qmp()
    guest = prepare(vm)
    monitor = Monitor()
    recorder = Recorder(monitor, RAW, guest.frame)
    recorder.start()
    started = time.monotonic()
    scene(vm, guest, monitor)
    recorder.stop()
    seconds = time.monotonic() - started
    print(f"{RAW}  {seconds:.1f} s  {recorder.frames} dumps ({recorder.frames / seconds:.0f}/s)")
    render(RAW, OUT)
    print(OUT)


if __name__ == "__main__":
    main()
