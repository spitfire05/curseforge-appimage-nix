# curseforge-appimage-nix

Nix Flake for the [CurseForge app](https://www.curseforge.com/download/app).

[![CI and smoke](https://github.com/spitfire05/curseforge-appimage-nix/actions/workflows/build.yml/badge.svg)](https://github.com/spitfire05/curseforge-appimage-nix/actions/workflows/build.yml)

## Usage

First, add this flake to your inputs:

```nix
curseforge = {
  url = "github:spitfire05/curseforge-appimage-nix";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

### Overlay

```nix
{
  outputs = { nixpkgs, curseforge, ... }: {
    nixosConfigurations.host = nixpkgs.lib.nixosSystem {
      modules = [
        { nixpkgs.overlays = [ curseforge.overlays.default ]; }
        # now `pkgs.curseforge` is available
      ];
    };
  };
}
```

### NixOS module

Installs the package to `environment.systemPackages`, including the `.desktop` entry under `share/applications` (discovered via `$XDG_DATA_DIRS`).

```nix
{
  imports = [ curseforge.nixosModules.default ];

  programs.curseforge.enable = true;
}
```

### Home Manager module

```nix
{
  imports = [ curseforge.homeManagerModules.default ];

  programs.curseforge.enable = true;
}
```

## Options

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `enable` | bool | `false` | Enable the package. |

## How it works

The AppImage is downloaded at build time with `fetchurl` (content-addressed, so its hash pins the exact binary), then wrapped so that running the generated binary invokes `nixpkgs#appimage-run` on the downloaded file. A `makeDesktopItem` entry is installed into `share/applications` so your desktop environment picks it up via the XDG spec. Icons are extracted from the AppImage (via `appimageTools.extract`) and installed to `share/icons/hicolor` for proper desktop integration.

Because the download URL carries no version, a new upstream release would break `fetchurl`'s hash check. The pin (`url`, `version`, `hash`) therefore lives in `pin.json` and is refreshed by `nix run .#update`: it prefetches the AppImage, unpacks it with `appimageTools.extract`, and reads the version from the embedded `curseforge.desktop` (`X-AppImage-Version`). `.github/workflows/update-appimage-hash.yml` runs it once a day and opens a pull request when the pin changes.

## Footnote

Not affiliated with CurseForge in any way. Just a QoL flake.
