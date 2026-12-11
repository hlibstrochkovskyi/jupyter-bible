"""Create a raw disk image with one FAT32 (LBA) partition at 1 MiB.

    mbr.py IMAGE SIZE_MB
"""

import struct
import sys
from pathlib import Path

SECTOR = 512
START = 2048
FAT32_LBA = 0x0C


def main() -> None:
    path, size_mb = Path(sys.argv[1]), int(sys.argv[2])
    sectors = size_mb * 1024 * 1024 // SECTOR
    entry = struct.pack(
        "<B3sB3sII", 0x00, b"\xfe\xff\xff", FAT32_LBA, b"\xfe\xff\xff", START, sectors - START
    )
    mbr = bytearray(SECTOR)
    mbr[446:462] = entry
    mbr[510:512] = b"\x55\xaa"
    with path.open("wb") as f:
        f.write(mbr)
        f.truncate(sectors * SECTOR)


if __name__ == "__main__":
    main()
