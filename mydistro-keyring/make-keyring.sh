#!/bin/bash
# Export the repo signing key into the keyring files and refresh PKGBUILD.
#   ./make-keyring.sh <KEYID>     (NAME=mydistro by default)
# Revoking a key: put its full fingerprint, one per line, in <NAME>-revoked,
# then rerun with the replacement key; pkgver is bumped to today's date.
set -euo pipefail
key=${1:?usage: $0 <KEYID>}
NAME=${NAME:-mydistro}
cd "$(dirname "$0")"
fpr=$(gpg --with-colons --fingerprint "$key" | awk -F: '/^fpr:/{print $10; exit}')
[ -n "$fpr" ] || { echo "key not found: $key" >&2; exit 1; }
gpg --export "$fpr" > "$NAME.gpg"
echo "$fpr:4:" > "$NAME-trusted"
[ -e "$NAME-revoked" ] || : > "$NAME-revoked"
sed -i "s/^pkgver=.*/pkgver=$(date +%Y%m%d)/" PKGBUILD
if command -v updpkgsums >/dev/null; then updpkgsums; else
    echo "updpkgsums missing (pacman-contrib); sha256sums left as-is" >&2
fi
echo "primary fingerprint: $fpr"
