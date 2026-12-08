# Custom CachyOS-based distro (gaming + KineticWE)

Tooling to build a gaming-focused distro on top of CachyOS: your own signed
pacman repo (with KineticWE built from source and any extra packages), a
keyring package, and a live/installer ISO with the KineticWE greeter and the
Calamares installer.

**Status: nothing here has been built or run.** It was written without an Arch
system. Expect to debug each stage in a VM, and treat the Calamares config in
particular as a starting point.

## Layout
| Directory | What it does |
|---|---|
| `kineticwe-repo/` | Builds KineticWE (`build.sh`) plus your own and AUR packages (`build-extra.sh`, `extra/`) in a clean chroot and publishes a signed pacman repo. |
| `mydistro-keyring/` | Ships your repo's public key as a pacman keyring package. |
| `archiso-profile/` | Builds the live ISO: CachyOS kernel, gaming packages, greetd autologin, Calamares. |
| `PKGBUILD`, `update.sh` | Older, unrelated: repackages Anthropic's Claude Desktop `.deb` (see bottom). |

## Build order
Do this on an Arch or CachyOS machine (a VM is fine) with `devtools`,
`pacman-contrib`, `archiso`, `git` and `gnupg` installed. Build in this order,
because each stage feeds the next.

1. **Pick names.** Choose your repo name and replace `mydistro` / `My Distro`
   in `mydistro-keyring/*`, `archiso-profile/overlay/pacman.conf` and
   `archiso-profile/overlay/airootfs/etc/calamares/`. Use your own branding,
   not CachyOS's.
2. **Make a signing key.**
   `gpg --quick-gen-key "My Distro Repo" ed25519 sign never`
   Back up the private key; never commit it.
3. **Build the repo** (KineticWE, ~4 packages, long build):
   `cd kineticwe-repo && GPGKEY=<KEYID> REPO_NAME=<repo> ./build.sh`
4. **Build the keyring:** `cd mydistro-keyring && ./make-keyring.sh <KEYID> && makepkg`,
   then copy the package into `kineticwe-repo/out/<repo>/x86_64/`.
5. **Build extras** (Calamares from the AUR, plus any PKGBUILDs you add under
   `kineticwe-repo/extra/`):
   `cd kineticwe-repo && GPGKEY=<KEYID> REPO_NAME=<repo> ./build-extra.sh`
   This also re-signs and regenerates the repo database to include the keyring.
6. **Host the repo.** Upload `kineticwe-repo/out/<repo>/x86_64/` to a static
   host and set that URL in `archiso-profile/overlay/pacman.conf`.
7. **Trust keys on the ISO build host:** your key (`pacman-key --add`,
   `--lsign-key`) and the CachyOS key (steps on cachyos.org; verify the
   fingerprint yourself).
8. **Add `mydistro-keyring` to `archiso-profile/packages.extra`**, uncomment
   NVIDIA packages if you need them, then `cd archiso-profile && sudo ./build-iso.sh`.
9. **Test the ISO in a VM:** UEFI and BIOS boot, the live session reaching
   KineticWE, Calamares launching, a full install, and the installed system
   booting to the Noctalia greeter.

## CI (optional)
`.github/workflows/build-repo.yml` builds KineticWE (and the keyring, once its
key files are committed) in an Arch container on GitHub Actions, signs it and
uploads the repo as an artifact, optionally deploying it to GitHub Pages.
Set secrets `GPG_PRIVATE_KEY` (armored, no passphrase) and `GPG_KEY_ID`; see the
header of the workflow for the optional variables. It rechecks every 12 hours
and rebuilds only when `qt6-base` or the KineticWE ref changed. It does not
build AUR/extra packages (those need a manual PKGBUILD review) or use CachyOS's
optimised builds, and it has not been run: the build may exceed GitHub's
6-hour limit, in which case use a self-hosted runner.

## Ongoing maintenance
- Rebuild the repo whenever CachyOS/Arch ships a new `qt6-base`: KineticWE
  pins the exact Qt version, and users otherwise get "breaks dependency" errors.
- Review upstream KineticWE changes before bumping `KWE_REF`; it is beta and
  partly LLM-written.
- Review every AUR `PKGBUILD` before building it.

## Known gaps
- Installer config (squashfs path, kernel copy, GRUB) is from memory.
- Whether KineticWE autostarts the installer on the live session is unknown.
- CachyOS package names for NVIDIA/gaming extras are unverified.
- Calamares branding uses a placeholder logo and slideshow.

---

## Claude Desktop PKGBUILD (older, unrelated)
Unofficial Arch Linux PKGBUILD that repackages Anthropic's official Claude Desktop
Linux (beta) `.deb`. It downloads the package from Anthropic at build time; nothing
proprietary is stored in this repo. Not affiliated with Anthropic, and Anthropic only
supports Debian-based distros.

```bash
./update.sh      # set pkgver + checksum from Anthropic's apt index
makepkg -si      # build and install (on Arch)
```

Untested on a real Arch install. Updates are manual: rerun `./update.sh` and rebuild.
