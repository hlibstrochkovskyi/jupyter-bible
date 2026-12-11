#!/usr/bin/env bash
# Packs the assembled notebook into vm/transfer.iso. The file is named
# HN.HC on the CD: short upper-case names survive any ISO9660 reader.

set -euo pipefail

cd "$(dirname "$0")/../.."
command -v xorriso >/dev/null || {
  echo "missing xorriso (Arch: pacman -S libisoburn)" >&2
  exit 1
}

python3 tools/assemble.py build/HolyNotebook.HC >/dev/null
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp build/HolyNotebook.HC "$stage/HN.HC"
mkdir -p vm
xorriso -as mkisofs -quiet -N -V HOLYNB -o vm/transfer.iso "$stage"
echo vm/transfer.iso
