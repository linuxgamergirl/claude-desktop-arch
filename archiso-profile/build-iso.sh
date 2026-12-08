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
sed -e 's/\s*#.*//' -e '/^\s*$/d' "$here/packages.extra" >> "$prof/packages.x86_64"

# --- Live user, greeter autologin, installer ------------------------------
root=$prof/airootfs
sed -i "s/@KERNEL@/$KERNEL/g" "$root/usr/local/bin/mydistro-postinstall.sh" \
    "$root"/etc/calamares/modules/*.conf
echo 'liveuser:x:1000:1000::/home/liveuser:/bin/bash' >> "$root/etc/passwd"
echo 'liveuser::14871::::::' >> "$root/etc/shadow"
echo 'liveuser:x:1000:' >> "$root/etc/group"
echo 'liveuser:!::' >> "$root/etc/gshadow"
sed -i 's|^file_permissions=(|file_permissions=(\n  ["/etc/sudoers.d/liveuser"]="0:0:0440"\n  ["/home/liveuser"]="1000:1000:750"\n  ["/usr/local/bin/mydistro-postinstall.sh"]="0:0:755"|' "$prof/profiledef.sh"
# greetd replaces the releng tty1 autologin; boot to graphical.target; NM on.
rm -f "$root/etc/systemd/system/getty@tty1.service.d/autologin.conf"
mkdir -p "$root/etc/systemd/system/graphical.target.wants" "$root/etc/systemd/system/multi-user.target.wants"
ln -sf /usr/lib/systemd/system/graphical.target "$root/etc/systemd/system/default.target"
ln -sf /usr/lib/systemd/system/greetd.service "$root/etc/systemd/system/display-manager.service"
ln -sf /usr/lib/systemd/system/greetd.service "$root/etc/systemd/system/graphical.target.wants/greetd.service"
ln -sf /usr/lib/systemd/system/NetworkManager.service "$root/etc/systemd/system/multi-user.target.wants/NetworkManager.service"
# Placeholder logo (solid-colour PNG). Replace with your own artwork.
python3 - "$root/etc/calamares/branding/mydistro/logo.png" <<'PY'
import sys, zlib, struct
w = h = 128
raw = b"".join(b"\x00" + b"\x89\xb4\xfa" * w for _ in range(h))
def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
open(sys.argv[1], "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))
PY

mkarchiso -v -w "$here/work/tmp" -o "$here/out" "$prof"
echo "==> ISO written to $here/out"
