#!/usr/bin/env bash
# Copies the assembled notebook onto vm/transfer.img, a small FAT32 disk
# the VM sees as its second IDE drive. TempleOS 5.03 reads files only
# from RedSea and FAT32, so a plain ISO9660 CD would not do.

set -euo pipefail

cd "$(dirname "$0")/../.."
box=tools/vm/box.sh
image=vm/transfer.img
part="$image@@1M"

python3 tools/assemble.py build/HolyNotebook.DD >/dev/null
mkdir -p vm
if [[ ! -f $image ]]; then
  python3 tools/vm/mbr.py "$image" 64
  $box mformat -i "$part" -F -v HOLYNB ::
fi
$box mdel -i "$part" "::/*" 2>/dev/null || true
$box mcopy -i "$part" build/HolyNotebook.DD ::/HN.DD
echo "$image"
