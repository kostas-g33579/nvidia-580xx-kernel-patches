#!/usr/bin/env bash
# Test-build the patched nvidia-580xx DKMS source against a kernel's headers
# WITHOUT installing anything. Usage: scripts/test-build.sh [linux-headers-pkg-file]
# Default: downloads the current repo linux-headers into the pacman cache.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
SRC=${NVIDIA_SRC:-/usr/src/nvidia-580.142}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
PKG=${1:-}
if [ -z "$PKG" ]; then
  sudo pacman -Sw --noconfirm linux-headers >/dev/null
  PKG=$(ls -t /var/cache/pacman/pkg/linux-headers-*-x86_64.pkg.tar.zst | head -1)
fi
mkdir "$W/hdr"; tar -C "$W/hdr" -xf "$PKG"
KVER=$(ls "$W/hdr/usr/lib/modules"); B="$W/hdr/usr/lib/modules/$KVER/build"
echo ">> kernel $KVER"
cp -r "$SRC" "$W/src"; cd "$W/src"
# Pristine source: apply our patches. If dkms.conf already lists them, the
# tree under /usr/src is unpatched (DKMS patches a copy at build time).
for p in "$HERE"/patches/*.patch; do echo ">> applying $(basename "$p")"; patch -p1 < "$p"; done
make -k -j"$(nproc)" IGNORE_PREEMPT_RT_PRESENCE=1 SYSSRC="$B" SYSOUT="$B" modules >"$W/build.log" 2>&1 \
  && { echo ">> OK"; find . -name '*.ko'; } \
  || { echo ">> FAILED, first errors:"; grep -nE "error|undefined" "$W/build.log" | head -30; trap - EXIT; echo "log kept in $W/build.log"; exit 1; }
