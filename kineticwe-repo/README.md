# Self-hosted KineticWE repo (Option B)

Builds [KineticWE](https://gitlab.com/theblackdon/kineticwe) from source in a
clean chroot and publishes it as your own signed pacman repo, so you control
when it is rebuilt against new Qt versions. **Untested**: written without an
Arch system to run it on. Expect to fix things on the first run.

## One-time setup
1. `sudo pacman -S devtools pacman-contrib git gnupg` (on CachyOS add
   `cachyos-devtools` if you want `cachyos-v3-build`).
2. Create a signing key: `gpg --quick-gen-key "My Distro Repo" ed25519 sign never`
3. Export its public key: `gpg --export --armor <KEYID> > mydistro.gpg`

## Build and publish
    GPGKEY=<KEYID> REPO_NAME=mydistro ./build.sh
Upload `out/mydistro/x86_64/` to any static host (GitHub Pages, S3, ...).

## Use it (users, or your archiso profile's pacman.conf)
    sudo pacman-key --add mydistro.gpg
    sudo pacman-key --lsign-key <FULL-FINGERPRINT>

    [mydistro]
    Server = https://your.host/mydistro/$arch

    sudo pacman -Syu kineticwe kineticwe-noctalia xdg-desktop-portal-kwe kineticwe-greeter

For a real distro, ship the public key in a `mydistro-keyring` package so it
arrives via pacman instead of a manual step.

## Maintenance
- Builds pin the exact `qt6-base` version (`KWE_ABI_PIN=1`), because
  KineticWE uses Qt private API. Rebuild whenever Arch/CachyOS ships a new Qt,
  or users get "breaks dependency qt6-base".
- Bump upstream with `KWE_REF=<commit-or-tag>`. Review upstream changes first:
  the README says parts of it are LLM-written and unaudited.
