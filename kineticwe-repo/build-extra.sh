#!/bin/bash
# Build your own packages and AUR packages into the same signed repo as
# KineticWE. Own packages: put a PKGBUILD in extra/<name>/. AUR: list names in
# extra/aur.txt. Same env as build.sh (GPGKEY required; REPO_NAME, CHROOT_CMD).
# Review every AUR PKGBUILD before building: AUR content is unvetted.
set -euo pipefail
: "${GPGKEY:?set GPGKEY}"
REPO_NAME=${REPO_NAME:-myrepo}
CHROOT_CMD=${CHROOT_CMD:-extra-x86_64-build}
here=$(cd "$(dirname "$0")" && pwd)
out=$here/out/$REPO_NAME/x86_64
work=$here/work/extra
mkdir -p "$out" "$work"

dirs=()
for d in "$here"/extra/*/; do [ -f "$d/PKGBUILD" ] && dirs+=("${d%/}"); done
while read -r name; do
    case "$name" in ''|\#*) continue ;; esac
    rm -rf "$work/$name"
    git clone --depth 1 "https://aur.archlinux.org/$name.git" "$work/$name"
    dirs+=("$work/$name")
done < "$here/extra/aur.txt"

for d in "${dirs[@]}"; do
    echo "==> $(basename "$d")"
    read -r -p "Reviewed $d/PKGBUILD? [y/N] " ok
    [ "$ok" = y ] || { echo "skipped"; continue; }
    # -r: also use packages already in the local repo (for chains of your own packages)
    (cd "$d" && "$CHROOT_CMD" -c -- -r "$out" 2>/dev/null || "$CHROOT_CMD" -c)
    cp "$d"/*.pkg.tar.zst "$out"/
done
for p in "$out"/*.pkg.tar.zst; do
    [ -e "$p.sig" ] || gpg --batch --detach-sign --local-user "$GPGKEY" "$p"
done
rm -f "$out/$REPO_NAME".db* "$out/$REPO_NAME".files*
repo-add --sign --key "$GPGKEY" "$out/$REPO_NAME.db.tar.zst" "$out"/*.pkg.tar.zst
