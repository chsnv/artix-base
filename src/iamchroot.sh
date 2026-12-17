#!/bin/sh -e
#
# artix-base — Phase 1: configuration inside the new root (via artix-chroot).
# Copyright (c) 2022 Maxwell Anderson (artix-installer, github.com/Zaechus/artix-installer)
# Copyright (c) 2025-2026 Cosqun Hesenov
#
# This program is free software: you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the Free
# Software Foundation, either version 3 of the License, or (at your option)
# any later version. See LICENSES/GPL-3.0.txt.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Env: INIT P2 FS CRYPT CRYPTPASS TZ HOST ROOTPASS LANGCODE KEYMAP USERNAME USERPASS

# --- clock ---
ln -sf "/usr/share/zoneinfo/$TZ" /etc/localtime
hwclock --systohc

# --- locale + console (chosen locale + az_AZ, matching the manual note) ---
for loc in "$LANGCODE.UTF-8 UTF-8" "az_AZ UTF-8"; do
	grep -qxF "$loc" /etc/locale.gen 2>/dev/null || printf '%s\n' "$loc" >> /etc/locale.gen
done
locale-gen
printf 'LANG=%s.UTF-8\n' "$LANGCODE" > /etc/locale.conf
printf 'KEYMAP=%s\n' "$KEYMAP" > /etc/vconsole.conf

# --- hostname + hosts ---
printf '%s\n' "$HOST" > /etc/hostname
[ "$INIT" = openrc ] && printf 'hostname="%s"\n' "$HOST" > /etc/conf.d/hostname
{
	printf '127.0.0.1\tlocalhost\n'
	printf '::1\t\tlocalhost\n'
	printf '127.0.1.1\t%s.localdomain\t%s\n' "$HOST" "$HOST"
} > /etc/hosts

# --- bootloader (ESP at /boot/efi, /boot lives on btrfs @) ---
if [ "$CRYPT" = y ]; then
	uuid=$(blkid -s UUID -o value "$P2")
	sed -i "s#^GRUB_CMDLINE_LINUX_DEFAULT=.*#GRUB_CMDLINE_LINUX_DEFAULT=\"cryptdevice=UUID=$uuid:root root=/dev/mapper/root\"#" /etc/default/grub
	sed -i 's/^#\(GRUB_ENABLE_CRYPTODISK=y\)/\1/' /etc/default/grub
fi
if grep -q '^GRUB_DISABLE_OS_PROBER' /etc/default/grub; then
	sed -i 's/^GRUB_DISABLE_OS_PROBER=.*/GRUB_DISABLE_OS_PROBER=false/' /etc/default/grub
else
	printf 'GRUB_DISABLE_OS_PROBER=false\n' >> /etc/default/grub
fi
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=artix --recheck
grub-install --target=x86_64-efi --efi-directory=/boot/efi --removable --recheck
grub-mkconfig -o /boot/grub/grub.cfg

# --- accounts ---
printf 'root:%s\n' "$ROOTPASS" | chpasswd
sed -i 's/^#[[:space:]]*\(%wheel ALL=(ALL\(:ALL\)\{0,1\}) ALL\)/\1/' /etc/sudoers
if [ "$USERNAME" ]; then
	useradd -m -G wheel -s /bin/bash "$USERNAME"
	printf '%s:%s\n' "$USERNAME" "$USERPASS" | chpasswd
fi

# --- core services (NetworkManager needs dbus) ---
rc-update add dbus default
rc-update add NetworkManager default
rc-update add sshd default
# a swapfile lives on a mounted subvolume: swap must wait for localmount
sed -i 's/^#[[:space:]]*\(rc_need="localmount"\)/\1/' /etc/conf.d/swap

# --- initramfs ---
if [ "$FS" = btrfs ]; then
	sed -i 's#^MODULES=.*#MODULES=(btrfs)#' /etc/mkinitcpio.conf
	sed -i 's#^BINARIES=.*#BINARIES=(/usr/bin/btrfs)#' /etc/mkinitcpio.conf
fi
if [ "$CRYPT" = y ]; then
	sed -i 's/^HOOKS=.*/HOOKS=(base udev autodetect keyboard keymap modconf block encrypt filesystems fsck)/' /etc/mkinitcpio.conf
else
	sed -i 's/^HOOKS=.*/HOOKS=(base udev autodetect keyboard keymap modconf block filesystems fsck)/' /etc/mkinitcpio.conf
fi
mkinitcpio -P
