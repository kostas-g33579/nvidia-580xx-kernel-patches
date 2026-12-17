# nvidia-580xx kernel compatibility patches (Arch Linux, DKMS)

Local patches that let the legacy NVIDIA **580.142** driver (`nvidia-580xx-dkms`)
build against newer Linux kernels than the package supports. Keep one patch per
breaking kernel series, so each can be dropped when the package catches up.

> **Built for and tested on Arch Linux** (`linux` + `nvidia-580xx-dkms` + `dkms`, GRUB, mkinitcpio).
> The patch itself is distro-agnostic kernel/DKMS source, but the scripts and workflow
> assume Arch tooling (`pacman`, `/var/cache/pacman/pkg`).

## Why
`pacman -Syu` pulls a new kernel, the DKMS hook runs `dkms install nvidia/580.142`,
the build fails (exit 10), and the new kernel boots without the nvidia module.
Workaround before this repo: `IgnorePkg = ... linux linux-headers` in `/etc/pacman.conf`.

## Patches

| Patch | Kernels | Fixes |
|---|---|---|
| `linux-7.2-compat.patch` | >= 7.2 (7.3.9 runs; 7.2.14 compiles) | see below |

### linux-7.2-compat.patch
1. **`strncpy` removed from the kernel** (`uvm_pmm_gpu.c`, `nvidia-modeset-linux.c`):
   `implicit declaration of function 'strncpy'`. Replaced with `strscpy` / a
   zero-padding memcpy helper (same semantics as `strncpy`).
2. **DRM rename `drm_atomic_state` -> `drm_atomic_commit`** (`nvidia-drm`): the struct and
   `drm_atomic_state_{alloc,clear,put,free,init,default_clear,default_release}` were renamed.
   A version-guarded shim in `nvidia-drm-conftest.h` maps the old names to the new ones.
3. **`conftest.sh` probes** for `drm_plane/crtc_helper_funcs.atomic_check` take
   `struct drm_atomic_state *` and so failed to compile, wrongly selecting the old
   per-object-state callback signature (errors in `nvidia-drm-crtc.c`). The two probes
   now use `struct drm_atomic_commit`.

Status: boots and runs on **7.3.9** with a GTX 1050 Ti (driver 580.142, `nvidia-drm modeset=1`).
7.2.14 is compile-tested only, and suspend/resume has not been tested.

## Usage
```sh
scripts/install.sh                     # copy patch into /usr/src/nvidia-580.142, register in dkms.conf
sudo dkms install nvidia/580.142 -k "$(ls /usr/lib/modules | sort -V | tail -1)"
```
`PATCH_MATCH` in `docs/dkms.conf.snippet` limits the patch to 7.2+ kernels, so older
kernels still build unpatched.

## Before upgrading to a new kernel (workflow for the next break)
```sh
scripts/test-build.sh                  # downloads new linux-headers (needs pacman-contrib), builds in a temp dir, installs nothing
```
If it fails, read the first compiler errors, add a new `patches/linux-X.Y-compat.patch`
(generate with `diff -ruN a b`), add a `PATCH[n]`/`PATCH_MATCH[n]` pair to
`docs/dkms.conf.snippet`, re-run `test-build.sh`, then `install.sh`, then upgrade.

Gotchas learned the hard way:
* Installing `linux-headers` alone triggers the DKMS remove hook for the running kernel's
  module, and the install hook fails until the matching `linux` package is installed.
  Test in a scratch dir instead (`test-build.sh`).
* Never run `pacman -Sy` alone; always `-Syu`.
* `nvidia-580xx-dkms`/`-utils` stay in `IgnorePkg` so a package update doesn't overwrite
  the patched `dkms.conf`.
* Rollback: old kernels stay in `/var/cache/pacman/pkg`; reinstall with `pacman -U` from a live USB.

## Layout
`patches/` patch files, `scripts/` helpers, `docs/` dkms.conf snippet. Changes are listed in `CHANGELOG.md`.
Driver source is NVIDIA's, under its own license; only the diffs are included here.
