# Updater: refreshes ./pin.json from the upstream AppImage. Run from the repo
# root with `nix run .#update`. Either the whole Pin is rewritten or, on any
# failure, pin.json is restored untouched. Change detection is left to git.
# Uses the host's `nix` (deliberately not in runtimeInputs).
{
  pkgs,
  appimage,
}:
pkgs.writeShellApplication {
  name = "update";
  runtimeInputs = with pkgs; [coreutils gnugrep jq];
  text = ''
    pin=pin.json
    if [ ! -f "$pin" ]; then
      echo "update: no ./$pin; run from the repo root" >&2
      exit 1
    fi

    backup="$(mktemp)"
    cp "$pin" "$backup"
    done=0
    finish() {
      if [ "$done" != 1 ]; then
        cp "$backup" "$pin"
        echo "update: failed, $pin restored" >&2
      fi
      rm -f "$backup" "$pin.tmp"
    }
    trap finish EXIT

    set_field() {
      jq --arg k "$1" --arg v "$2" '.[$k] = $v' "$pin" >"$pin.tmp"
      mv "$pin.tmp" "$pin"
    }

    url="$(jq -r .url "$pin")"
    old_hash="$(jq -r .hash "$pin")"
    old_version="$(jq -r .version "$pin")"

    echo "update: prefetching $url" >&2
    new_hash="$(nix store prefetch-file --hash-type sha256 --json \
      --name "$(basename "$url")" "$url" | jq -r .hash)"

    if [ "$new_hash" = "$old_hash" ]; then
      echo "update: pin up to date ($old_version, $old_hash)"
      done=1
      exit 0
    fi

    # Phase 2: the AppImage contents can only be built once the new hash is
    # in the Pin; the version is read from the embedded desktop file.
    set_field hash "$new_hash"
    contents="$(nix build --no-link --print-out-paths .#contents)"
    desktop="$contents/${appimage.pname}.desktop"
    version="$(grep -m1 '^X-AppImage-Version=' "$desktop" | cut -d= -f2- || true)"
    if [ -z "$version" ]; then
      echo "update: no X-AppImage-Version in $desktop" >&2
      exit 1
    fi
    set_field version "$version"

    done=1
    echo "update: hash    $old_hash -> $new_hash"
    echo "update: version $old_version -> $version"
  '';
}
