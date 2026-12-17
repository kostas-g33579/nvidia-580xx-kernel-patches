#!/usr/bin/env bash
# Test-build the patched nvidia-580xx DKMS source against a kernel's headers
# WITHOUT installing anything. Usage: scripts/test-build.sh [linux-headers-pkg-file]
# Default: downloads the newest repo linux-headers into the pacman cache, using a
# temporary package database so the system one is not touched.
# Needs pacman-contrib (checkupdates) for the default download.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
SRC=${NVIDIA_SRC:-/usr/src/nvidia-580.142}
CACHE=${PACMAN_CACHE:-/var/cache/pacman/pkg}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
PKG=${1:-}
if [ -z "$PKG" ]; then
  command -v checkupdates >/dev/null || { echo "error: install pacman-contrib, or pass a linux-headers package file" >&2; exit 1; }
  # checkupdates exits 2 when nothing is pending; only 1 is a failure.
  rc=0; CHECKUPDATES_DB="$W/db" checkupdates >/dev/null || rc=$?
  [ "$rc" != 1 ] || { echo "error: could not sync the temporary package database" >&2; exit 1; }
  sudo pacman -Sw --noconfirm --dbpath "$W/db" linux-headers >/dev/null
  FILE=$(pacman -Sp --dbpath "$W/db" --print-format '%n %f' linux-headers | awk '$1=="linux-headers"{print $2}')
  PKG="$CACHE/$FILE"
fi
mkdir "$W/hdr"; tar -C "$W/hdr" -xf "$PKG"
KVER=$(ls "$W/hdr/usr/lib/modules"); B="$W/hdr/usr/lib/modules/$KVER/build"
echo ">> kernel $KVER"
cp -r "$SRC" "$W/src"; cd "$W/src"
# DKMS patches a copy at build time, so the tree under /usr/src is unpatched.
# Apply the same patches DKMS would for this kernel (PATCH_MATCH).
PATCH=(); PATCH_MATCH=()
source "$HERE/docs/dkms.conf.snippet"
for i in "${!PATCH[@]}"; do
  match=${PATCH_MATCH[$i]:-}
  if [[ -n $match && ! $KVER =~ $match ]]; then echo ">> skipping ${PATCH[$i]}"; continue; fi
  echo ">> applying ${PATCH[$i]}"; patch -p1 < "$HERE/patches/${PATCH[$i]}"
done
make -k -j"$(nproc)" IGNORE_PREEMPT_RT_PRESENCE=1 SYSSRC="$B" SYSOUT="$B" modules >"$W/build.log" 2>&1 \
  && { echo ">> OK"; find . -name '*.ko'; } \
  || { echo ">> FAILED, first errors:"; grep -nE "error|undefined" "$W/build.log" | head -30; trap - EXIT; echo "log kept in $W/build.log"; exit 1; }
