#!/usr/bin/env bash
# Install patches into the DKMS source tree and register them in dkms.conf.
# Safe to re-run: the registered block is replaced with the current snippet.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
SRC=${NVIDIA_SRC:-/usr/src/nvidia-580.142}
SNIPPET="$HERE/docs/dkms.conf.snippet"
BEGIN='# >>> local kernel compat patches >>>'
END='# <<< local kernel compat patches <<<'
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT

# dkms.conf without our entries: drop the marked block, then any unmarked lines
# that older versions of this script appended.
sed "/^$BEGIN\$/,/^$END\$/d" "$SRC/dkms.conf" >"$W/marked"
grep -vxFf "$SNIPPET" "$W/marked" >"$W/base" || true

# Refuse to overwrite PATCH entries that belong to the package.
for idx in $(grep -oE '^PATCH\[[0-9]+\]' "$SNIPPET"); do
  if grep -qF "$idx=" "$W/base"; then
    echo "error: $SRC/dkms.conf already defines $idx; renumber docs/dkms.conf.snippet" >&2
    exit 1
  fi
done

{ cat "$W/base"; echo "$BEGIN"; cat "$SNIPPET"; echo "$END"; } >"$W/new"
sudo mkdir -p "$SRC/patches"
sudo cp "$HERE"/patches/*.patch "$SRC/patches/"
sudo install -m644 "$W/base" "$SRC/dkms.conf.orig"
sudo install -m644 "$W/new" "$SRC/dkms.conf"
echo "Installed. Rebuild with: sudo dkms install nvidia/580.142 -k <kernel>"
