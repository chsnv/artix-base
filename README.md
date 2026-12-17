# artix-base

![Artix Linux](https://img.shields.io/badge/OS-Artix%20Linux-10a0cc?logo=artixlinux&logoColor=white)
![Init](https://img.shields.io/badge/init-OpenRC-555)
![License](https://img.shields.io/badge/license-MIT%20%2B%20GPL--3.0-blue)

Reproducible **Artix Linux (OpenRC)** installation and configuration backup.
From a minimal live ISO, a `git clone` and a few scripts rebuild the full
desktop: partitions, packages, services, KDE settings and system tweaks.

**Stack:** btrfs (`@` · `@home` · `@var`) · UEFI GRUB · linux-zen + linux-lts ·
NetworkManager · KDE Plasma (or i3) · PipeWire · zram swap.

---

## Contents

- [Installation phases](#installation-phases)
- [Quick start](#quick-start)
- [Repository layout](#repository-layout)
- [Keeping the backup current](#keeping-the-backup-current)
- [Hardware notes](#hardware-notes)
- [Changelog](#changelog)
- [Credits and license](#credits-and-license)

## Installation phases

| Phase | Script | Purpose |
|:-----:|--------|---------|
| 1 | `install.sh` | Partition, format, `basestrap`, fstab, GRUB, locale, user |
| 2 | `src/kde.sh` / `src/i3wm.sh` | Desktop packages, PipeWire, OpenRC services |
| 3 | `src/aur.sh` | `yay` bootstrap and AUR packages |
| 4 | `src/dotfiles.sh restore` | Shell and KDE Plasma configuration |
| 5 | `src/snapshots.sh` | snapper + snap-pac + grub-btrfs (bootable snapshots) |
| 6 | `src/system.sh` | zram, battery charge limit, logging, `/etc` tweaks |

Phase 1 runs from the live ISO; phases 2–6 run after the first boot as a
regular `wheel` user (not root). Phases 2–6 are designed to be safe to re-run;
Phase 1 erases the target disk.

## Quick start

### 1. Base system (live ISO)

Boot the Artix **OpenRC** ISO (login `artix` / `artix`). Ethernet works out of
the box; for Wi-Fi use `connmanctl`:

```sh
connmanctl
  enable wifi
  scan wifi
  services                    # -> wifi_xxxx_managed_psk
  agent on
  connect wifi_xxxx_managed_psk
  quit
```

Then install:

```sh
sudo pacman -Sy git
git clone https://github.com/chsnv/artix-base.git
cd artix-base && ./install.sh
```

The installer asks for locale, target disk (**erased**), filesystem, optional
swapfile and LUKS encryption, timezone, hostname and user. When it finishes:
`poweroff`, remove the ISO, boot.

ESP size and btrfs mount options are set at the top of `src/installer.sh`.

### 2. Desktop and configuration (after first boot)

```sh
git clone https://github.com/chsnv/artix-base.git && cd artix-base
./src/kde.sh                  # KDE Plasma (or ./src/i3wm.sh)
./src/aur.sh                  # yay + AUR packages
./src/dotfiles.sh restore     # shell + KDE settings (existing files backed up)
./src/snapshots.sh            # optional: btrfs snapshots in GRUB
./src/system.sh               # zram, battery limit, logs, /etc tweaks
chsh -s /bin/zsh              # optional: zsh as login shell
```

Reboot once at the end so module options and services take effect.

> **Tips**
> - Missing packages: install `artix-archlinux-support` and enable `[extra]`
>   and `[lib32]` in `/etc/pacman.conf`.
> - Secrets go in `~/.zshrc.local` (git-ignored); see
>   `dotfiles/.zshrc.local.example` for the expected variable names.
> - Snapshot rollback: pick **Artix snapshots** in GRUB, then
>   `sudo snapper rollback`.

## Repository layout

```text
install.sh               Phase 1 front-end (prompts, then runs src/installer.sh)
src/
  installer.sh           partitioning, btrfs subvolumes, basestrap, fstab
  iamchroot.sh           in-chroot setup: locale, GRUB, users, services
  kde.sh  i3wm.sh        desktop phase (packages/kde.txt or packages/i3.txt)
  aur.sh                 yay + packages/aur.txt
  dotfiles.sh            capture / restore of packages/dotfiles.list
  snapshots.sh           snapper + grub-btrfsd (OpenRC service)
  system.sh              installs system/etc/ into /etc
packages/
  kde.txt                native packages     (pacman -Qqen, minus Phase 1 base)
  aur.txt                foreign packages    (pacman -Qqem)
  services-openrc.txt    default-runlevel services (minus Phase 1 core)
  dotfiles.list          tracked config files, relative to $HOME
  i3.txt                 i3 package set
dotfiles/                captured shell + KDE configuration (scrubbed)
config/                  i3 and polybar configuration
system/etc/              conf.d, local.d, modprobe.d, modules-load.d, sysctl.d
```

### System tweaks (`system/etc/`)

| Area | Files | Effect |
|------|-------|--------|
| Swap | `conf.d/zramen`, `local.d/zswap-off.start` | zram swap (50% RAM, zstd); zswap off. No swap writes to the SSD. |
| Battery | `modules-load.d/huawei_wmi.conf`, `local.d/battery-limit.start` | Charging stops at 80 %, resumes below 70 %. |
| Logging | `local.d/log-trim.start` (+ syslog-ng edit in `system.sh`) | `/var/log/kernel.log` and `/var/log/errors.log`, each capped at 10 MB at boot. |
| Wi-Fi | `modprobe.d/iwlwifi.conf`, `iwlmvm.conf`, `iwl_ax_disable.conf`, `cfg80211.conf` | Intel Wi-Fi stability (no power save, 802.11ax off), region AZ. |
| Graphics | `modprobe.d/i915.conf` | PSR and DC states off (screen flicker fix; costs some battery). |
| Hardening | `sysctl.d/*.conf`, `modprobe.d/blacklist-rds.conf` | Kernel pointer/BPF/kexec restrictions, RDS disabled. |

`system.sh` backs up any file it replaces as `*.bak-artix-base`.

## Keeping the backup current

After changing settings or packages on the live machine:

```sh
cd ~/Documents/artix-base
./src/dotfiles.sh capture                                    # shell + KDE
pacman -Qqem > packages/aur.txt                              # AUR packages
cp /etc/conf.d/zramen system/etc/conf.d/                     # any changed /etc file
git diff                                                     # review before committing
```

`capture` is built for a **public** repository: it redacts secret-looking
variables and tokens, LAN IP addresses, desktop file names and recent
screenshot paths, then aborts if anything secret-like survives. Always review
`git diff` before pushing.

## Hardware notes

Built and tested on a **Huawei MateBook (MCLF-XX)**: Intel Core i5-12450H,
Intel Wi-Fi, WD SN740 NVMe. These parts are hardware-specific; remove them on
other machines before running `src/system.sh`:

- `modules-load.d/huawei_wmi.conf` and `local.d/battery-limit.start` (Huawei only)
- `modprobe.d/i915.conf` (Intel graphics)
- `modprobe.d/iw*.conf` (Intel Wi-Fi)

Kernel command line used on this machine (`/etc/default/grub`, not automated):

```text
loglevel=3 quiet notsimplefb mem_sleep_default=s2idle iwlwifi.power_save=0 iwlmvm.power_scheme=1
```

## Changelog

Notable changes are recorded in [CHANGELOG.md](CHANGELOG.md).

## Credits and license

The Phase 1 installer (`install.sh`, `src/installer.sh`, `src/iamchroot.sh`)
is derived from [artix-installer](https://github.com/Zaechus/artix-installer)
by Maxwell Anderson and is licensed under the
[GNU GPL v3.0 or later](LICENSES/GPL-3.0.txt).

All other files are © 2025–2026 Cosqun Hesenov under the [MIT License](LICENSE).
