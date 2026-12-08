#!/bin/bash
# Build KineticWE from source in a clean chroot and publish it to a local,
# signed pacman repo (kineticwe-repo/out/<repo>/x86_64). Run on Arch/CachyOS
# with `devtools` (or cachyos-devtools), `pacman-contrib` and gnupg installed.
#
#   GPGKEY=<your-key-id> ./build.sh
#
# Env (all optional except GPGKEY):
#   GPGKEY      key that signs packages and the repo database (required)
#   REPO_NAME   pacman repo name              (default: myrepo)
#   KWE_REF     upstream git ref to build     (default: master)
#   CHROOT_CMD  clean-chroot builder          (default: extra-x86_64-build;
#               use cachyos-v3-build for x86-64-v3 CachyOS-optimised builds)
#   KWE_ABI_PIN 1 = pin the exact qt6-base version (default 1). Rebuild when
#               Qt changes, or `pacman -Syu` will report a broken dependency.
set -euo pipefail

: "${GPGKEY:?set GPGKEY to the key id used to sign packages}"
REPO_NAME=${REPO_NAME:-myrepo}
KWE_REF=${KWE_REF:-master}
CHROOT_CMD=${CHROOT_CMD:-extra-x86_64-build}
export KWE_ABI_PIN=${KWE_ABI_PIN:-1}

here=$(cd "$(dirname "$0")" && pwd)
work=$here/work
out=$here/out/$REPO_NAME/x86_64
mkdir -p "$out"

if [ -d "$work/kineticwe/.git" ]; then
    git -C "$work/kineticwe" fetch --depth 1 origin "$KWE_REF"
    git -C "$work/kineticwe" checkout -f FETCH_HEAD
else
    mkdir -p "$work"
    git clone https://gitlab.com/theblackdon/kineticwe.git "$work/kineticwe"
    git -C "$work/kineticwe" checkout "$KWE_REF"
fi
echo "==> Building KineticWE at $(git -C "$work/kineticwe" rev-parse HEAD)"

# -c: clean the chroot first. KWE_ABI_PIN must reach makepkg inside the chroot;
# if the built packages lack a qt6-base=<ver> dependency, the variable was not
# forwarded (check with `pacman -Qi`) and the PKGBUILD needs it set directly.
(cd "$work/kineticwe" && "$CHROOT_CMD" -c) || \
    { echo "build failed; see chroot output above" >&2; exit 1; }

cp "$work"/kineticwe/*.pkg.tar.zst "$out"/
for p in "$out"/*.pkg.tar.zst; do
    [ -e "$p.sig" ] || gpg --batch --detach-sign --local-user "$GPGKEY" "$p"
done
rm -f "$out/$REPO_NAME".db* "$out/$REPO_NAME".files*
repo-add --sign --key "$GPGKEY" "$out/$REPO_NAME.db.tar.zst" "$out"/*.pkg.tar.zst
echo "==> Repo ready in $out; upload that directory to any static host."
