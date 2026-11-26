# Unofficial Arch repackaging of Anthropic's official Claude Desktop Linux (beta) .deb.
# Claude Desktop is proprietary; this downloads Anthropic's package at build time.
# Keep pkgver in sync with the apt index by running ./update.sh.
pkgname=claude-desktop
pkgver=5.1231.2
pkgrel=1
pkgdesc="Claude Desktop (official Debian build repackaged for Arch)"
arch=('x86_64' 'aarch64')
url="https://code.claude.com/docs/en/desktop-linux"
license=('LicenseRef-Anthropic')
options=('!strip' '!debug')
depends=('gtk3' 'libnotify' 'nss' 'xdg-utils' 'at-spi2-core' 'libdrm' 'mesa' 'libxcb' 'libsecret' 'libxtst' 'util-linux-libs' 'xdg-desktop-portal' 'alsa-lib')
optdepends=('gnome-keyring: credential storage'
            'qemu-full: Cowork VM'
            'edk2-ovmf: Cowork VM (x86_64 UEFI)'
            'virtiofsd: Cowork VM file sharing')
_base="https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop"
source_x86_64=("claude-desktop_${pkgver}_amd64.deb::${_base}/claude-desktop_${pkgver}_amd64.deb")
source_aarch64=("claude-desktop_${pkgver}_arm64.deb::${_base}/claude-desktop_${pkgver}_arm64.deb")
noextract=("claude-desktop_${pkgver}_amd64.deb" "claude-desktop_${pkgver}_arm64.deb")
sha256sums_x86_64=('eb4d16c9aff0a696366d88728f74fa55136be7cfde3c1fe35af4062b45955b6f')
sha256sums_aarch64=('SKIP')

prepare() {
  mkdir -p "$srcdir/deb"
  bsdtar -xf "$srcdir"/claude-desktop_*.deb -C "$srcdir/deb"
  mkdir -p "$srcdir/root"
  bsdtar -xf "$srcdir"/deb/data.tar.* -C "$srcdir/root"
}

package() {
  cp -a "$srcdir/root/." "$pkgdir/"
  # Arch has no apt: drop the repo/keyring registration the .deb ships.
  rm -rf "$pkgdir/etc/apt" "$pkgdir/usr/share/keyrings"
  # Electron's setuid sandbox helper, if bundled.
  find "$pkgdir" -name chrome-sandbox -exec chmod 4755 {} +
}
