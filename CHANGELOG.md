# Changelog

## 2026-12-17

### Fixed
- `install.sh`: patches added after the first install are now registered. The
  entries live in a marked block in `dkms.conf` that is replaced on every run,
  including the unmarked lines written by the earlier script.
- `install.sh`: stops with an error instead of overwriting `PATCH[n]` entries the
  package already defines.
- `test-build.sh`: downloads the newest `linux-headers` through a temporary
  package database, so a stale local database can no longer give a false OK.
- `test-build.sh`: applies only the patches whose `PATCH_MATCH` matches the
  kernel being tested, as DKMS does.

### Changed
- `test-build.sh` needs `pacman-contrib` unless a package file is passed.
- New patches must be listed in `docs/dkms.conf.snippet` to be test-built.

## 2026-12-17 - initial version

### Added
- `linux-7.2-compat.patch` for NVIDIA 580.142.
- `install.sh`, `test-build.sh`, `dkms.conf` snippet and README.
