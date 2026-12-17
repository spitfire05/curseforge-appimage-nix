{
  pkgs,
  appimage,
}: let
  pname = appimage.pname;
  desktopEntry = appimage.desktopEntry;

  appimageFile = pkgs.fetchurl {
    url = appimage.url;
    hash = appimage.hash;
  };

  # AppImage contents: the unpacked AppImage tree. Icons come from here, and
  # the Updater reads X-AppImage-Version from its embedded desktop file.
  contents = pkgs.appimageTools.extract {
    inherit pname;
    version = appimage.version;
    src = appimageFile;
  };

  desktopFile = pkgs.makeDesktopItem {
    name = pname;
    desktopName = desktopEntry.name;
    comment = desktopEntry.comment;
    icon = desktopEntry.icon;
    exec = pname;
    terminal = false;
    categories = desktopEntry.categories;
  };
in
  pkgs.stdenv.mkDerivation {
    pname = appimage.pname;
    version = appimage.version;

    nativeBuildInputs = [pkgs.makeWrapper];

    # The downloaded AppImage is referenced directly in the install phase,
    # so nothing needs unpacking/building here.
    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;

    installPhase = ''
      runHook preInstall

      install -Dm755 ${appimageFile} "$out/share/${pname}/${pname}.AppImage"

      hicolor=${contents}/usr/share/icons/hicolor
      for icon in "$hicolor"/*/apps/${pname}.png; do
        [ -e "$icon" ] || continue
        install -Dm644 "$icon" "$out/share/icons/hicolor/''${icon#"$hicolor"/}"
      done

      # AppImage is executed through `nixpkgs#appimage-run`, which
      # handles extracting/mounting the archive at runtime.
      makeWrapper ${pkgs.appimage-run}/bin/appimage-run \
        "$out/bin/${pname}" \
        --add-flags "$out/share/${pname}/${pname}.AppImage"

      # XDG desktop entry (discovered via $XDG_DATA_DIRS).
      install -Dm644 ${desktopFile}/share/applications/${pname}.desktop \
        "$out/share/applications/${pname}.desktop"

      runHook postInstall
    '';

    passthru = {inherit contents;};

    meta = {
      license = pkgs.lib.licenses.unfree;
    };
  }
