# AGENTS.md

## Development commands
- `NIXPKGS_ALLOW_UNFREE=1 nix build --impure` — build package (CI command; the package is unfree)
- `nix build .#contents` — AppImage contents only (free, no `--impure` needed)
- `nix run .#update` — Updater: refresh `pin.json` from upstream (run from repo root)
- `nix fmt .` — format with alejandra (flake formatter; bare `nix fmt` waits on stdin); `nix fmt -- --check .` for verification
- `nix flake check` — eval outputs (emits a warning for the custom "homeManagerModules" attr)
- `nix develop` — shell with alejandra; or `direnv allow` (`.envrc` = `use flake`)

## AppImage pinning & updates (key gotcha)
- The upstream URL is versionless; the Pin in `pin.json` (`url`, `version`, SRI `hash`) fixes the exact binary via `fetchurl`. Terms: see `GLOSSARY.md`.
- Never hand-edit `pin.json`; run `nix run .#update` (`nix/update.nix`). It prefetches, writes the hash, builds `.#contents`, reads `X-AppImage-Version` from the embedded `curseforge.desktop`, writes the version, and restores `pin.json` on any failure. Exit 0 whether or not anything changed: check `git diff pin.json`.
- `.github/workflows/update-appimage-hash.yml` runs the Updater daily (and on dispatch), then `nix build` and opens a PR if `pin.json` changed.
- PRs from update workflow use GITHUB_TOKEN → do not trigger `build.yml`; always `nix build` locally before merge if branch protection applies.

## Repository structure & boundaries
- `flake.nix` reads `pin.json`, owns the rest of the metadata (`pname`, desktop entry), outputs, system list (x86_64-linux only), overlays, modules, `apps.update`, formatter, devShells.
- `nix/package.nix` — fetchurl + `appimageTools.extract` (AppImage contents, exposed as `passthru.contents` / `packages.*.contents`) + stdenv mkDerivation (dontUnpack/dontBuild, icons copied from contents, makeWrapper for appimage-run + makeDesktopItem).
- `nix/update.nix` — the Updater (`writeShellApplication`; uses the host's `nix`).
- `nix/module.nix` — shared; sets `environment.systemPackages` or `home.packages` under `programs.curseforge.enable`.
- No tests, no codegen, no language-specific tooling.

## Conventions
- Format Nix with alejandra (not nixpkgs-fmt or others).
- `result` and `.direnv` are build artifacts (see `.gitignore`).
- Modules are intentionally non-configurable beyond enable (package + desktop fixed).

## Agent skills

### Issue tracker

Issues live in GitHub Issues for spitfire05/curseforge-appimage-nix, managed with the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
