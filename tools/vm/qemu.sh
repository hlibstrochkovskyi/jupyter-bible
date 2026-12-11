#!/usr/bin/env bash
# Starts the TempleOS virtual machine.
#
#   qemu.sh install   boot the TempleOS ISO to install onto the disk
#   qemu.sh           boot the installed disk with the transfer CD
#
# Expects vm/TempleOS.ISO; creates vm/disk.qcow2 on first use.
# Control sockets: vm/qmp.sock (tools/vm/qmp.py) and vm/monitor.sock.

set -euo pipefail

cd "$(dirname "$0")/../.."
mkdir -p vm

for tool in qemu-system-x86_64 qemu-img; do
  command -v "$tool" >/dev/null || {
    echo "missing $tool (Arch: pacman -S qemu-desktop)" >&2
    exit 1
  }
done

[[ -f vm/disk.qcow2 ]] || qemu-img create -q -f qcow2 vm/disk.qcow2 2G

accel=(-accel tcg)
[[ -w /dev/kvm ]] && accel=(-enable-kvm -cpu host)

cd_image=vm/transfer.iso
boot=c
if [[ "${1:-}" == install ]]; then
  [[ -f vm/TempleOS.ISO ]] || {
    echo "put the TempleOS 5.03 ISO at vm/TempleOS.ISO" >&2
    exit 1
  }
  cd_image=vm/TempleOS.ISO
  boot=d
fi
[[ -f "$cd_image" ]] || tools/vm/pack.sh

exec qemu-system-x86_64 \
  "${accel[@]}" \
  -machine pc \
  -smp 2 \
  -m 1G \
  -drive file=vm/disk.qcow2,format=qcow2,if=ide,index=0 \
  -drive file="$cd_image",media=cdrom,if=ide,index=2 \
  -boot "$boot" \
  -audiodev pa,id=speaker \
  -machine pcspk-audiodev=speaker \
  -display gtk,zoom-to-fit=on \
  -qmp unix:vm/qmp.sock,server,nowait \
  -monitor unix:vm/monitor.sock,server,nowait \
  -name HolyNotebook
