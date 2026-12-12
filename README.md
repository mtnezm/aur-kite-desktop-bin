# kite-desktop-bin

Arch Linux [AUR](https://aur.archlinux.org/packages/kite-desktop-bin) package for
the desktop app of [Kite](https://github.com/kite-org/kite), a Kubernetes dashboard
(desktop beta). It repackages upstream's prebuilt `kite-<version>-linux-amd64.tar.gz`.

```sh
yay -S kite-desktop-bin   # or paru, or: git clone https://aur.archlinux.org/kite-desktop-bin.git && makepkg -si
```

## Notes

- Installed to `/opt/kite` (the same layout as upstream's `.deb`), with `/usr/bin/kite`
  and a desktop entry. Kite's built-in updater turns itself off when it cannot write
  next to its install directory, so updates come through pacman only.
- Besides the pinned SHA-256, `prepare()` checks upstream's Ed25519 signature of the
  archive (from the release's `update-linux-amd64.json`) against the key upstream
  builds into the app.
- Bug reports about the app go [upstream](https://github.com/kite-org/kite/issues);
  packaging issues go in the AUR comments.

## How it is maintained

This repository is the source of the AUR package. The `aur` workflow
(`.github/workflows/aur.yml`):

- runs daily, and `ci/update.sh` bumps `pkgver` when upstream publishes a release
  that includes the Linux desktop archive;
- builds the package in a clean Arch container, runs `namcap` and an install test;
- commits the bump and pushes `PKGBUILD`, `.SRCINFO` and `LICENSE` to the AUR.

A push to `main` (for example a `pkgrel` bump) builds and publishes the same way.
Keep `.SRCINFO` in sync: `makepkg --printsrcinfo > .SRCINFO`.

The package files are licensed under [0BSD](LICENSE); Kite itself is Apache-2.0.
