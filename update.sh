#!/bin/bash
# Set pkgver and checksums from Anthropic's apt index (picks the newest listed version).
set -euo pipefail
base=https://downloads.claude.ai/claude-desktop/apt/stable
idx=$(curl -fsS "$base/dists/stable/main/binary-amd64/Packages")
ver=$(printf '%s\n' "$idx" | awk '/^Version:/{print $2}' | sort -V | tail -n1)
[ -n "$ver" ] || { echo "version not found" >&2; exit 1; }
sha=$(printf '%s\n' "$idx" | awk -v v="$ver" '/^Version:/{c=($2==v)} c&&/^SHA256:/{print $2; exit}')
sed -i.bak -e "s/^pkgver=.*/pkgver=$ver/" -e "s/^sha256sums_x86_64=.*/sha256sums_x86_64=('$sha')/" PKGBUILD && rm -f PKGBUILD.bak
echo "pkgver=$ver sha256(amd64)=$sha"
echo "aarch64 checksum stays SKIP; set it from binary-arm64/Packages if needed."
