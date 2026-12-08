#!/bin/bash
# Run by Calamares inside the target. Undoes live-only settings and enables the
# Noctalia greeter on the installed system.
set -eu
KERNEL=@KERNEL@

# Greeter: plain login screen, no liveuser autologin.
cat > /etc/greetd/config.toml <<'CFG'
[terminal]
vt = 1

[default_session]
command = "/usr/bin/noctalia-greeter-session"
user = "greeter"
CFG
systemctl enable greetd.service
ln -sf /usr/lib/systemd/system/greetd.service /etc/systemd/system/display-manager.service
systemctl set-default graphical.target
systemctl enable NetworkManager.service

# Live-only leftovers.
rm -f /etc/sudoers.d/liveuser /etc/motd
rm -rf /etc/calamares /home/liveuser
userdel liveuser 2>/dev/null || true
rm -f /etc/systemd/system/getty@tty1.service.d/autologin.conf

# Boot: the live image uses the archiso initramfs hooks; restore a normal preset.
rm -f /etc/mkinitcpio.conf.d/archiso.conf
cat > "/etc/mkinitcpio.d/$KERNEL.preset" <<PRE
ALL_kver="/boot/vmlinuz-$KERNEL"
PRESETS=('default' 'fallback')
default_image="/boot/initramfs-$KERNEL.img"
fallback_image="/boot/initramfs-$KERNEL-fallback.img"
fallback_options="-S autodetect"
PRE
mkinitcpio -P
