# Glossary

**AppImage**: CurseForge's upstream Linux release: a self-contained ELF executable with an embedded SquashFS. Fetched from a version-less URL.

**Pin**: the exact AppImage this flake builds: `url`, `hash` (SRI) and `version`, stored in `pin.json`. Only the Updater writes it.
_Avoid_: lock, hash file.

**AppImage contents**: the unpacked AppImage tree (`packages.x86_64-linux.contents`). Icons, the embedded `curseforge.desktop` and `X-AppImage-Version` are read from it.
_Avoid_: squashfs extract, unpacked image.

**Updater**: `nix run .#update`. Refreshes the Pin from upstream, or leaves it untouched if anything fails. Used by CI and maintainers.
_Avoid_: update script, hash bump.

**Desktop entry**: the XDG `.desktop` file the package installs under `share/applications`.
