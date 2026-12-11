"""Convert binary PPM files to PNG (next to them), 2x nearest-neighbour."""

import struct
import sys
import zlib
from pathlib import Path

SCALE = 2


def read_ppm(path: Path) -> tuple[int, int, bytes]:
    data = path.read_bytes()
    fields = []
    pos = 0
    while len(fields) < 4:
        while data[pos : pos + 1].isspace():
            pos += 1
        end = pos
        while not data[end : end + 1].isspace():
            end += 1
        fields.append(data[pos:end])
        pos = end
    magic, width, height, _ = fields
    if magic != b"P6":
        raise ValueError(f"{path}: not a binary PPM")
    return int(width), int(height), data[pos + 1 :]


def chunk(kind: bytes, body: bytes) -> bytes:
    return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))


def write_png(path: Path, width: int, height: int, rgb: bytes) -> None:
    rows = []
    for y in range(height):
        row = rgb[y * width * 3 : (y + 1) * width * 3]
        wide = b"".join(row[x * 3 : x * 3 + 3] * SCALE for x in range(width))
        rows.extend([b"\x00" + wide] * SCALE)
    header = struct.pack(">IIBBBBB", width * SCALE, height * SCALE, 8, 2, 0, 0, 0)
    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(b"".join(rows), 9))
        + chunk(b"IEND", b"")
    )


def main() -> None:
    for name in sys.argv[1:]:
        src = Path(name)
        width, height, rgb = read_ppm(src)
        write_png(src.with_suffix(".png"), width, height, rgb)
        print(src.with_suffix(".png"))


if __name__ == "__main__":
    main()
