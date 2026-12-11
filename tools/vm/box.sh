#!/usr/bin/env bash
# Runs a VM tool (qemu, qemu-img, xorriso) from the host when it is
# installed there, otherwise inside a small container built from
# tools/vm/Dockerfile with the repo mounted at the same path.

set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
image=holynotebook-vm

if command -v "$1" >/dev/null; then
  exec "$@"
fi

command -v docker >/dev/null || {
  echo "need $1 on the host or docker" >&2
  exit 1
}
docker image inspect "$image" >/dev/null 2>&1 ||
  docker build -q -t "$image" "$root/tools/vm" >/dev/null

flags=(--rm -i --network host -u "$(id -u):$(id -g)" -v "$root:$root" -w "$PWD")
[[ -e /dev/kvm ]] && flags+=(--device /dev/kvm)
exec docker run "${flags[@]}" --name "${BOX_NAME:-hn-$1-$$}" "$image" "$@"
