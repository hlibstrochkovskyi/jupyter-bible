#!/usr/bin/env bash
# Starts the TempleOS virtual machine.
#
#   qemu.sh install   boot the TempleOS ISO to install onto the disk
#   qemu.sh           boot the installed disk with the transfer disk
#
# Expects vm/TempleOS.ISO; creates vm/disk.qcow2 on first use.
# vm/transfer.img (FAT32, see pack.sh) is the second IDE drive.
# Control sockets: vm/qmp.sock (tools/vm/qmp.py) and vm/monitor.sock.
# Host QEMU opens a window; containerised QEMU serves VNC on :5900.

set -euo pipefail

cd "$(dirname "$0")/../.."
mkdir -p vm
box=tools/vm/box.sh

[[ -f vm/disk.qcow2 ]] || $box qemu-img create -q -f qcow2 vm/disk.qcow2 2G

[[ -f vm/TempleOS.ISO ]] || {
  echo "put the TempleOS 5.03 ISO at vm/TempleOS.ISO" >&2
  exit 1
}
[[ -f vm/transfer.img ]] || tools/vm/pack.sh
boot=c
[[ "${1:-}" == install ]] && boot=d

if command -v qemu-system-x86_64 >/dev/null; then
  screen=(-display gtk,zoom-to-fit=on -audiodev pa,id=speaker)
else
  screen=(-display vnc=127.0.0.1:0 -audiodev none,id=speaker)
fi

rm -f vm/qmp.sock vm/monitor.sock
BOX_NAME=hn-vm exec $box qemu-system-x86_64 \
  -accel kvm -accel tcg \
  -machine pc,pcspk-audiodev=speaker \
  -smp 2 \
  -m 1G \
  -drive file=vm/disk.qcow2,format=qcow2,if=ide,index=0 \
  -drive file=vm/transfer.img,format=raw,if=ide,index=1,file.locking=off \
  -drive file=vm/TempleOS.ISO,media=cdrom,if=ide,index=2 \
  -boot "$boot" \
  "${screen[@]}" \
  -qmp unix:vm/qmp.sock,server,nowait \
  -monitor unix:vm/monitor.sock,server,nowait \
  -name HolyNotebook
