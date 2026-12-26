# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
entries are grouped by date, newest first.

## 2026-12-26

### Added
- `yay` wrapper in `dotfiles/.zshrc`: after a full upgrade (`yay`, `yay -Syu`)
  it also installs `linux-zen` and its headers from Arch `[extra]` when that
  version is newer than the installed one, since `[galaxy]` lags behind.

## 2026-12-20

### Removed
- `opencode-desktop` from `packages/kde.txt`, and the leftover opencode entries
  in the captured `.zshrc` and `plasmanotifyrc` (the app is no longer installed).

## 2026-12-17

### Added
- **Phase 6 — `src/system.sh`** with `system/etc/`, restoring system-level
  configuration into `/etc` (replaced files are backed up as `*.bak-artix-base`):
  - zram swap via `zramen` (50% of RAM, zstd); zswap disabled. Replaces disk
    swap, so swapping causes no SSD writes.
  - Battery charge limit 70–80 % through `huawei_wmi` (Huawei laptops), applied
    at every boot.
  - syslog-ng now writes `/var/log/kernel.log` and `/var/log/errors.log`
    (previously all log destinations were disabled); boot-time trim keeps each
    under 10 MB since the system has no logrotate.
  - Existing `modprobe.d`, `modules-load.d` and `sysctl.d` tweaks (Intel Wi-Fi,
    i915, Wi-Fi region, kernel hardening) are now part of the backup.
- `wireless-regdb` package (Wi-Fi regulatory database).
- Dotfiles now also track `krunnerrc`, `spectaclerc`, `ktrashrc`,
  `baloofilerc`, `kded5rc` and `systemsettingsrc`.
- `CHANGELOG.md` and `LICENSES/GPL-3.0.txt`.

### Changed
- Package and service manifests regenerated from the live machine.
- KDE Plasma and shell configuration recaptured.
- `dotfiles.sh capture` additionally strips LAN IP addresses, desktop icon
  file names and last screenshot paths before anything is committed.
- Phase 1 is OpenRC-only; the unused dinit option is removed (phases 2–6
  never supported dinit).
- README rewritten: phases, layout, backup workflow, hardware notes, credits.

### Fixed
- `install.sh` pointed to a non-existent `src/desktop.sh`; it now names
  `src/kde.sh` / `src/i3wm.sh`.
- A swapfile created by Phase 1 could be activated before its subvolume was
  mounted; `iamchroot.sh` now sets `rc_need="localmount"` for the OpenRC swap
  service (behaviour lost during the 2026-08 rewrite).
- Licensing: the Phase 1 installer is derived from
  [artix-installer](https://github.com/Zaechus/artix-installer) (GPL-3.0) and
  had been relabelled MIT. Those three files are GPL-3.0-or-later again, with
  upstream attribution; the rest of the repository remains MIT.

### Removed
- `dotfiles/.fonts.conf` (no longer present on the system).
- Packages and services that were uninstalled locally (e.g. MariaDB,
  PostgreSQL, CUPS, Wine, VLC).

## 2026-08-14

### Added
- i3 window manager option: `src/i3wm.sh`, `packages/i3.txt`, custom
  `config/i3` and `config/polybar`.
- Wi-Fi connection instructions for the live ISO.
- **Phase 5 — `src/snapshots.sh`**: snapper, snap-pac, grub-btrfs and an
  OpenRC `grub-btrfsd` service.

### Changed
- Desktop phase split into `src/kde.sh` and `src/i3wm.sh`.

## 2026-08-12 – 2026-08-13

### Added
- **Phase 2** desktop script with package and service manifests captured from
  the live machine.
- **Phase 3 — `src/aur.sh`**: `yay` bootstrap and AUR package set.
- **Phase 4 — `src/dotfiles.sh`**: secret-safe capture and restore of shell
  and KDE configuration.

### Changed
- Phase 1 reworked for this machine: btrfs `@`/`@home`/`@var`, ESP at
  `/boot/efi` (200 MiB), NetworkManager, linux-zen + linux-lts, `az_AZ`
  locale, sshd, wheel user.

## 2024-12-22

### Added
- Initial import of [artix-installer](https://github.com/Zaechus/artix-installer)
  v2.2.0 by Maxwell Anderson (GPL-3.0) as the base installer.
