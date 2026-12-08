# mydistro-keyring

Ships your repo's public signing key as a pacman keyring so users and the ISO
get it through `pacman -S mydistro-keyring` instead of manual `pacman-key` steps.
**Untested with makepkg** (no Arch system); the key export script was tested
against a throwaway GPG key.

## Use
1. Rename `mydistro` to your repo name in `PKGBUILD`, `mydistro-keyring.install`
   and `make-keyring.sh` (or run the script with `NAME=yourrepo`, and rename the
   other two by hand).
2. `./make-keyring.sh <KEYID>` writes `<name>.gpg`, `<name>-trusted` and
   `<name>-revoked`, bumps `pkgver` and runs `updpkgsums` if available.
3. Build it with `makepkg` and add it to your repo:
   `cd ../kineticwe-repo` and copy the package into `out/<repo>/x86_64/`,
   then sign it and rerun `repo-add` (or let `build.sh` pick it up).
4. Add `mydistro-keyring` to `archiso-profile/packages.extra`.

## Chicken-and-egg
The keyring lives in your own signed repo, so first install needs the key
trusted by hand once (`pacman-key --add`, `--lsign-key`). The ISO build host
does the same. After that, key rotations arrive as normal package updates.
Commit only your real public key; never the private key.

## Rotating or revoking
Add the old fingerprint to `<name>-revoked`, replace the key, rerun the script
(it bumps `pkgver` to today's date) and publish.
