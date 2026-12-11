"""Record the VM screen, then render the final video from it.

Frames are not taken from the VGA card: TempleOS writes 16-colour planar
VGA one bit plane at a time and every write traps into QEMU, so the card
almost always holds a mix of old and new planes. Instead the recorder
reads gr.dc2 straight out of guest RAM with pmemsave. That is the
finished 640x480 frame, one colour index per byte, mouse pointer
included, which TempleOS composes in a fraction of a millisecond before
pushing it to VGA. TempleOS maps memory 1:1, so its address is physical.

Raw frames go into a lossless FFV1 file stamped with wall-clock time;
render() turns that into the final mp4.
"""

import socket
import subprocess
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MONITOR = ROOT / "vm" / "monitor.sock"
DUMP = ROOT / "build" / "frame.raw"
WIDTH, HEIGHT = 640, 480
CAPTURE_FPS = 30
SCALE = 2
FPS = 30

# TempleOS palette, index -> (r, g, b).
PALETTE = [
    (0x00, 0x00, 0x00), (0x00, 0x00, 0xAA), (0x00, 0xAA, 0x00), (0x00, 0xAA, 0xAA),
    (0xAA, 0x00, 0x00), (0xAA, 0x00, 0xAA), (0xAA, 0x55, 0x00), (0xAA, 0xAA, 0xAA),
    (0x55, 0x55, 0x55), (0x55, 0x55, 0xFF), (0x55, 0xFF, 0x55), (0x55, 0xFF, 0xFF),
    (0xFF, 0x55, 0x55), (0xFF, 0x55, 0xFF), (0xFF, 0xFF, 0x55), (0xFF, 0xFF, 0xFF),
]
# Per-channel byte maps; upper bits of a pixel byte are flags, not colour.
CHANNEL = [bytes(PALETTE[i & 15][c] for i in range(256)) for c in range(3)]


class Monitor:
    """Human monitor client. QEMU serves one client per socket, so the
    recorder and the scene share one instance; a lock keeps them apart."""

    def __init__(self, path: Path = MONITOR):
        self.sock = socket.socket(socket.AF_UNIX)
        self.sock.connect(str(path))
        self.lock = threading.Lock()
        self._prompt()

    def _prompt(self) -> bytes:
        buf = b""
        while not buf.endswith(b"(qemu) "):
            buf += self.sock.recv(4096)
        return buf

    def run(self, line: str) -> bytes:
        with self.lock:
            self.sock.sendall(line.encode() + b"\n")
            return self._prompt()

    def peek(self, address: int, width: str = "g") -> int:
        """Read one guest value: b, h, w or g for 1, 2, 4 or 8 bytes."""
        reply = self.run(f"xp /1{width}x {address:#x}").decode(errors="replace")
        return int(reply.rsplit(":", 1)[1].split()[0], 16)


class Recorder(threading.Thread):
    def __init__(self, monitor: Monitor, out: Path, frame_address: int):
        super().__init__(daemon=True)
        self.monitor = monitor
        self.out = out
        self.address = frame_address
        self.stopping = threading.Event()
        self.frames = 0

    def run(self) -> None:
        DUMP.parent.mkdir(parents=True, exist_ok=True)
        ffmpeg = subprocess.Popen(
            [
                "ffmpeg", "-y", "-loglevel", "error",
                "-f", "rawvideo", "-pix_fmt", "gbrp", "-s", f"{WIDTH}x{HEIGHT}",
                "-use_wallclock_as_timestamps", "1", "-i", "-",
                "-fps_mode", "passthrough", "-c:v", "ffv1", str(self.out),
            ],
            stdin=subprocess.PIPE,
        )
        size = WIDTH * HEIGHT
        next_at = time.monotonic()
        while not self.stopping.is_set():
            # Quoted: HMP would read "size /path" as a division.
            self.monitor.run(f'pmemsave {self.address:#x} {size} "{DUMP}"')
            index = DUMP.read_bytes()
            r, g, b = (index.translate(table) for table in CHANNEL)
            ffmpeg.stdin.write(g + b + r)
            self.frames += 1
            next_at += 1 / CAPTURE_FPS
            time.sleep(max(0.0, next_at - time.monotonic()))
        ffmpeg.stdin.close()
        ffmpeg.wait()

    def stop(self) -> None:
        self.stopping.set()
        self.join()


def render(raw: Path, out: Path) -> None:
    """Constant 30 fps, 2x nearest-neighbour, H.264 that any player opens."""
    subprocess.run(
        [
            "ffmpeg", "-y", "-loglevel", "error", "-i", str(raw),
            "-vf", f"fps={FPS},scale=iw*{SCALE}:ih*{SCALE}:flags=neighbor",
            "-c:v", "libx264", "-preset", "slow", "-crf", "12",
            "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(out),
        ],
        check=True,
    )
