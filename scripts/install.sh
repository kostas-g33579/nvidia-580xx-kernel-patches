#!/usr/bin/env bash
# Install patches into the DKMS source tree and register them in dkms.conf.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
SRC=${NVIDIA_SRC:-/usr/src/nvidia-580.142}
sudo mkdir -p "$SRC/patches"
sudo cp "$HERE"/patches/*.patch "$SRC/patches/"
grep -q "linux-7.2-compat.patch" "$SRC/dkms.conf" || { sudo cp "$SRC/dkms.conf" "$SRC/dkms.conf.orig"; sudo tee -a "$SRC/dkms.conf" <"$HERE/docs/dkms.conf.snippet" >/dev/null; }
echo "Installed. Rebuild with: sudo dkms install nvidia/580.142 -k <kernel>"
