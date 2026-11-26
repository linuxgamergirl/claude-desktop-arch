# claude-desktop-arch

Unofficial Arch Linux PKGBUILD that repackages Anthropic's official Claude Desktop
Linux (beta) `.deb`. It downloads the package from Anthropic at build time; nothing
proprietary is stored in this repo. Not affiliated with Anthropic, and Anthropic only
supports Debian-based distros.

```bash
./update.sh      # set pkgver + checksum from Anthropic's apt index
makepkg -si      # build and install (on Arch)
```

Untested on a real Arch install. Updates are manual: rerun `./update.sh` and rebuild.
