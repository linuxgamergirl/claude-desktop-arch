# archiso profile

`build-iso.sh` copies the stock `releng` profile, applies the overlay in this
directory and builds a live ISO with `mkarchiso`. **Untested**: written without
an Arch system. Expect to debug the first build.

## What it changes
- `overlay/pacman.conf`: adds your repo and the CachyOS repos ahead of Arch's.
- `KERNEL` (default `linux-cachyos`): swaps the kernel and renames the boot
  entries and mkinitcpio preset to match. `KERNEL=linux` gives a plain Arch kernel.
- `packages.extra`: appended to the releng package list. Includes the four
  KineticWE packages from `../kineticwe-repo`.
- Branding via `ISO_NAME` / `ISO_LABEL`. Use your own name and logo, not CachyOS's.

## Before building
1. Edit the `[mydistro]` URL in `overlay/pacman.conf`.
2. On the build host, trust your repo key (`pacman-key --add`, `--lsign-key`)
   and the CachyOS key, following cachyos.org's repo instructions. Verify
   fingerprints yourself. If you drop CachyOS, remove its repo blocks.
3. `sudo pacman -S archiso`, then `sudo ./build-iso.sh`. The ISO lands in `out/`.

## Not done yet
- No graphical installer: the ISO ships `archinstall`. Adding Calamares means
  packaging it with your branding and configs.
- The greeter is installed but not enabled; KineticWE's `kineticwe-setup-greeter`
  is interactive. The live session starts on a TTY: run `start-kineticwe`.
- Test in a VM (UEFI and BIOS) before anything else.

## Greeter and installer (added later, all untested)
- Live ISO: greetd autologs `liveuser` into KineticWE, which should autostart
  Calamares (`overlay/airootfs/home/liveuser/.config/autostart`). I don't know
  if KineticWE honours XDG autostart; if not, launch it from the app drawer or
  run `sudo calamares`.
- Installed system: `usr/local/bin/mydistro-postinstall.sh` (run by Calamares)
  writes a plain greetd config, enables `greetd` and NetworkManager, removes
  the live user and restores a normal initramfs preset.
- Calamares is AUR-only on Arch. `kineticwe-repo/build-extra.sh` builds it into
  your repo (see `kineticwe-repo/extra/aur.txt`), along with any PKGBUILDs you
  drop in `kineticwe-repo/extra/<name>/`.
- The Calamares branding uses a placeholder logo and slideshow; replace them.
- Calamares config details (squashfs path, kernel copy, grub) are from memory.
  Expect to iterate on it in a VM.
