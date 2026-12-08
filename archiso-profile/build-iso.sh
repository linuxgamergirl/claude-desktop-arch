#!/bin/bash
# Assemble an archiso profile from the stock releng profile plus this
# directory's overlay, then build the ISO. Run as root on Arch/CachyOS with
# `archiso` installed.
#
#   sudo ./build-iso.sh
#
# Env (optional):
#   ISO_NAME     file/volume name       (default: mydistro)
#   ISO_LABEL    boot menu title        (default: "My Distro")
#   KERNEL       linux-cachyos | linux  (default: linux-cachyos)
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run as root (mkarchiso needs it)" >&2; exit 1; }

ISO_NAME=${ISO_NAME:-mydistro}
ISO_LABEL=${ISO_LABEL:-My Distro}
KERNEL=${KERNEL:-linux-cachyos}

here=$(cd "$(dirname "$0")" && pwd)
base=/usr/share/archiso/configs/releng
[ -d "$base" ] || { echo "install the archiso package first" >&2; exit 1; }

prof=$here/work/profile
rm -rf "$here/work"; mkdir -p "$here/work"
cp -a "$base" "$prof"

# Overlay: pacman.conf, extra airootfs files.
cp "$here/overlay/pacman.conf" "$prof/pacman.conf"
cp -a "$here/overlay/airootfs/." "$prof/airootfs/"

# Branding.
sed -i -e "s|^iso_name=.*|iso_name=\"$ISO_NAME\"|" \
       -e "s|^iso_label=.*|iso_label=\"${ISO_NAME^^}_\$(date --date=\"@\${SOURCE_DATE_EPOCH:-\$(date +%s)}\" +%Y%m)\"|" \
       -e "s|^iso_publisher=.*|iso_publisher=\"$ISO_LABEL\"|" \
       -e "s|^iso_application=.*|iso_application=\"$ISO_LABEL Live/Rescue\"|" \
       "$prof/profiledef.sh"

# Packages: swap the kernel if needed, then append ours.
if [ "$KERNEL" != linux ]; then
    sed -i -e "/^linux\$/d" -e "/^linux-headers\$/d" "$prof/packages.x86_64"
    echo "$KERNEL" >> "$prof/packages.x86_64"
    # Boot entries and the mkinitcpio preset name the kernel files; rename them.
    grep -rlE 'vmlinuz-linux|initramfs-linux' "$prof" \
        | xargs sed -i -e "s/vmlinuz-linux\b/vmlinuz-$KERNEL/g" \
                       -e "s/initramfs-linux\(-fallback\)\?\.img/initramfs-$KERNEL\1.img/g"
    preset=$prof/airootfs/etc/mkinitcpio.d
    mv "$preset/linux.preset" "$preset/$KERNEL.preset"
fi
grep -vE '^\s*(#|$)' "$here/packages.extra" >> "$prof/packages.x86_64"

mkarchiso -v -w "$here/work/tmp" -o "$here/out" "$prof"
echo "==> ISO written to $here/out"
