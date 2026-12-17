{
  description = "CurseForge AppImage";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = {
    self,
    nixpkgs,
  }: let
    # The Pin (url, version, hash) is data, rewritten only by `nix run .#update`.
    pin = builtins.fromJSON (builtins.readFile ./pin.json);

    appimage = rec {
      pname = "curseforge";
      inherit (pin) version url hash;
      desktopEntry = {
        name = "CurseForge";
        comment = "CurseForge desktop app";
        icon = pname;
        categories = [
          "Network"
          "FileTransfer"
        ];
      };
    };

    mkPackage = pkgs: appimage:
      import ./nix/package.nix {inherit pkgs appimage;};
    mkModule = target: import ./nix/module.nix {inherit appimage target;};

    eachSystem = nixpkgs.lib.genAttrs [
      "x86_64-linux"
    ];

    pkgsFor = system: nixpkgs.legacyPackages.${system};
  in {
    formatter = eachSystem (system: (pkgsFor system).alejandra);

    packages = eachSystem (system: rec {
      default = mkPackage (pkgsFor system) appimage;
      # AppImage contents: the unpacked AppImage tree.
      contents = default.contents;
    });

    apps = eachSystem (system: {
      update = {
        type = "app";
        program = "${import ./nix/update.nix {
          pkgs = pkgsFor system;
          inherit appimage;
        }}/bin/update";
        meta.description = "Refresh pin.json from the upstream AppImage";
      };
    });

    overlays.default = final: _prev: {
      ${appimage.pname} = mkPackage final appimage;
    };

    nixosModules.default = mkModule "nixos";
    homeManagerModules.default = mkModule "home-manager";

    devShells = eachSystem (system: {
      default = (pkgsFor system).mkShellNoCC {
        packages = with pkgsFor system; [
          alejandra
        ];
      };
    });
  };
}
