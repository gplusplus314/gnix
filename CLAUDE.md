# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

gnix is a **public** Nix flake of reusable dotfiles: Home Manager user
environments (Linux/KDE Plasma, macOS, headless CLI) plus NixOS and nix-darwin
role modules. Machines are not defined here. Each machine has a **private** host
flake that consumes gnix as an input via `gnix.lib.mkHost`; it is cloned into
`hosts/<name>` (gitignored) and is what the machine actually rebuilds against.
Never put hostnames, disk UUIDs, hardware specifics, or secrets in this repo; they
belong in the private host repo.

## Commands

```sh
nix develop                      # once: installs the pre-commit hooks
nix fmt                          # format (nixfmt-tree via treefmt)
nix flake check --no-build       # evaluate all outputs (also a pre-commit hook)
nix run                          # rebuild this machine's hosts/<hostname> against this checkout
nix run . -- test                # any rebuild action; also --host <name>, extra flags pass through
nix run .#update                 # update gnix + hosts/<hostname> inputs, apply, commit + push locks
scripts/install [--host <name>]  # Nix, ~/gnix and host repo clones if missing, then nix run
nix build .#homeConfigurations.portable.activationPackage --impure   # build only
```

Portable configs read `$USER`, `$HOME`, and the current system from the
environment, so anything touching `homeConfigurations.portable*` needs
`--impure`.

`nix run` (`apps.<system>.{default,apply}`, `scripts/apply.sh`) runs
`nixos-rebuild` or `darwin-rebuild` under sudo on `hosts/<host>`, with the gnix
input overridden by this checkout: tracked files only, dirty included. It
works from anywhere in the checkout, including inside a host repo. With no
host flake, it asks whether to run `apps.<system>.portable`
(`scripts/portable.sh`) instead; with no terminal, it runs it without asking
unless `/run/current-system` exists (NixOS or nix-darwin). `scripts/install`
installs Nix if missing, clones gnix to `~/gnix` unless run from a checkout,
clones `gnix-host-<host>` into `hosts/<host>` if missing (offering `gh auth
login` when that fails), then runs `nix run`.

Pre-commit hooks: treefmt, ripsecrets, `nix flake check --no-build`, and a
`private-paths` guard that rejects staged paths under `hosts/`, `secrets/`, or
key/env-looking filenames.

## Architecture

- `flake.nix` is the whole public API:
  - `homeModules` (`headless`, `darwin`, `linux-desktop`), `nixosModules`
    (`desktop`), and `darwinModules` (`desktop`) expose the role profiles in
    `profiles/` by name, so host flakes don't depend on this repo's layout.
  - `homeConfigurations.portable{,-darwin,-linux-desktop}` are built by
    the `portable` app, via `nix run` or `scripts/install` (also runnable
    via `curl | bash` from GitHub).
  - `lib.mkHost { hostName, nixos?, darwin?, home?, inputs? }` produces a host
    flake's `nixosConfigurations.<host>`, `darwinConfigurations.<host>`,
    `homeConfigurations."<user>@<host>"`, `checks`, and `formatter`. Darwin
    hosts don't get `networking.hostName` (the Mac or its MDM owns it). Host
    `inputs` are merged over gnix's, so host-only inputs (e.g.
    `nixos-hardware`) are declared and locked in the host flake.
    `home.modules` may name gnix `homeModules` by string.
  - All modules receive `inputs` (merged) and `gnix` (this flake) via
    specialArgs; home modules also receive `user`.
  - `pkgs.unstable` is an overlay for nixpkgs-unstable packages; the base is
    the pinned stable release. It and `allowUnfree` live in
    `modules/common/nixpkgs.nix`, shared by the NixOS and darwin roles and
    standalone home configs.
- `profiles/` compose `modules/`: `profiles/home/headless.nix` is the base that
  `darwin` and `linux-desktop` import; `profiles/nixos/desktop.nix` is the
  NixOS role; `profiles/darwin/desktop.nix` is the nix-darwin role, which
  leaves `nix.*` alone (hosts run Determinate Nix with `nix.enable = false`).
  Profiles set defaults with `lib.mkDefault` where hosts are expected to
  override (e.g. kernel).
- `modules/nixos/debug.nix` defines `gnix.debug.enable`; `mkHost` emits a
  `checks.*.debug-disabled` that throws if a host leaves it on.
- `modules/home/plasma/` builds custom KDE pieces from source inside Nix: a C++
  KWin effect (`kwin/effect`, CMake), a KWin script, and a QML plasmoid whose
  `@accent@` placeholder is substituted from the single `accent` color in
  `default.nix`.
- `modules/home/vim/nvim/` is a LazyVim config (via `lazyvim-nix`) in Lua.

`OUT_OF_BAND_CONFIG.md` lists manual setup Nix can't do (1Password CLI
integration and SSH agent, which the shared SSH config depends on, plus macOS
installs and permissions).

## Style

`.editorconfig`: 2-space indent for Nix and Lua. Run `nix fmt` before
committing.
