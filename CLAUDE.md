# CLAUDE.md

gnix is a **public** Nix flake of reusable dotfiles. It has Home Manager
environments for Linux with KDE Plasma, macOS, and headless machines, plus
NixOS and nix-darwin role modules. It defines no machines.

Each machine has a **private** host flake that calls `gnix.lib.mkHost`. Host
repos are cloned into `hosts/<name>`, which is gitignored, and each machine
rebuilds against its host flake.

## Rules

- Never put hostnames, disk UUIDs, hardware specifics, or secrets in gnix. They
  belong in the host repo. The pre-commit hook checks staged paths, not
  contents, so `git grep` for each name in `hosts/` before you commit.
- Ask before you run `nix run`, `nix run .#update`, `scripts/install`, or
  `nix run .#portable`. They change the live machine, and `update` pushes to
  GitHub. Their `sudo` can't prompt from an agent shell.
- Flakes see only git-tracked files. `git add` a new file before you evaluate
  or build.
- Run `nix fmt` before you commit. `.editorconfig` sets 2-space indent for Nix
  and Lua.
- Put a temporary nixpkgs-unstable workaround in
  `modules/common/temporary/<id>.nix` under a `# gnix-temporary:` marker.
  `nix run` fails once it expires; remove it with the `gnix-cleanup-temporary`
  skill.

## Commands

```sh
nix develop                                # once: install the pre-commit hooks
nix fmt                                    # format with nixfmt-tree
nix flake check --no-build --all-systems   # evaluate every output for Linux and macOS
nix build .#homeConfigurations.portable.activationPackage --impure
nix run .#temporary                        # read-only: fail if a temporary workaround expired
```

To check a host against this checkout without switching, run from
`hosts/<host>`:

```sh
nix build .#nixosConfigurations.<host>.config.system.build.toplevel \
  --override-input gnix ../.. --no-write-lock-file
nix eval .#darwinConfigurations.<host>.config.system.build.toplevel.drvPath \
  --override-input gnix ../.. --no-write-lock-file   # macOS host, from Linux
```

These change the machine:

```sh
nix run                          # rebuild hosts/<hostname> against this checkout
nix run . -- test                # any rebuild action; also --host <name>; extra flags pass through
nix run .#update                 # update inputs, apply, commit and push both flake.lock files
scripts/install [--host <name>]  # install Nix, clone gnix and the host repo if missing, nix run
```

## Apps and scripts

Each flake app is a `writeShellApplication` around a `scripts/*.sh` file. The
`.sh` files have no shebang. Shellcheck runs when the app builds.

- `apply`, also `default`, is `scripts/apply.sh`.
  - It finds the checkout with `git rev-parse` and steps out of
    `hosts/<name>`. `GNIX` overrides the checkout.
  - It runs `temporary` first and stops if a workaround has expired.
  - The host is `scutil --get LocalHostName` on macOS and `uname -n` on Linux.
    `--host <name>` overrides it.
  - It runs `nixos-rebuild` or `darwin-rebuild` under sudo with
    `--override-input gnix <checkout>`. Dirty tracked files apply without a
    commit.
  - With no host flake, it asks whether to run the portable app. With no
    terminal, it runs the portable app unless `/run/current-system` exists.
- `update` is `scripts/update.sh`.
  - It updates gnix's inputs and the host's inputs except `gnix`, then applies.
  - It commits and pushes gnix's `flake.lock`, re-pins the host's `gnix` from
    GitHub, then commits and pushes the host's `flake.lock`.
  - `git push` publishes every unpushed commit on the branch, not only the lock.
  - It refuses to run if either repo has changes besides `flake.lock`.
- `portable` is `scripts/portable.sh`. It builds and activates
  `homeConfigurations.portable`. If you answer yes to GUI apps, it uses
  `portable-darwin` or `portable-linux-desktop` instead.
- `temporary` is `scripts/temporary.sh`. It is read-only. It prints each
  temporary workaround's expiry signals from `lib.temporary` and GitHub, and
  exits 1 if one has expired.
- `scripts/install` is plain bash because it runs before Nix exists. It is also
  the `curl | bash` entry point.
  - It installs Determinate Nix if missing.
  - It clones gnix to `~/gnix`, unless it runs from a checkout.
  - It clones `gnix-host-<host>` into `hosts/<host>`. If the clone fails, it
    offers `gh auth login` and retries.
  - On macOS, with a host flake, it installs Homebrew if missing.
  - It then runs `nix run`.

## Architecture

`flake.nix` is the whole public API.

- `homeModules.{headless,darwin,linux-desktop}`, `nixosModules.desktop`, and
  `darwinModules.desktop` name the role profiles in `profiles/`. Host flakes use
  these names, not paths into this repo.
- `lib.mkHost { hostName, nixos?, darwin?, home?, inputs? }` returns
  `nixosConfigurations`, `darwinConfigurations`,
  `homeConfigurations."<user>@<host>"`, `checks`, and `formatter`.
  - Host `inputs` are merged over gnix's. A host-only input, such as
    `nixos-hardware`, is declared and locked in the host flake.
  - `home.modules` may name a gnix `homeModules` entry by string.
- Every module gets the merged `inputs` and `gnix`, this flake, as
  specialArgs. Home modules also get `user`.
- `homeConfigurations.portable*` read `$USER`, `$HOME`, and the current system
  from the environment, so they need `--impure`.

Layout:

- `profiles/` compose `modules/`. `profiles/home/headless.nix` is the base that
  `darwin.nix` and `linux-desktop.nix` import. Profiles use `lib.mkDefault`
  where hosts are expected to override, such as the kernel.
- `modules/common/nixpkgs.nix` sets `allowUnfree` and the `pkgs.unstable`
  overlay for nixpkgs-unstable packages. The base is the pinned stable release.
  The NixOS role, the darwin role, and standalone home configs share it.
- `modules/nixos/steam.nix` defines `gnix.steam.enable`. Window placement and
  tiling exemptions are in `modules/home/plasma/steam.nix`; the KWin effect
  detects native games by their `SteamLaunch` ancestor process.
- `modules/nixos/debug.nix` defines `gnix.debug.enable`. The
  `checks.*.debug-disabled` from `mkHost` throws if a host leaves it on.
- `modules/home/plasma/` builds a C++ KWin effect with CMake, a KWin script, and
  a QML plasmoid from source. The plasmoid's `@accent@` placeholder is set
  from `accent` in `modules/home/plasma/default.nix`.
- `modules/home/vim/nvim/` is a LazyVim config in Lua, through `lazyvim-nix`.

## macOS

- Hosts run Determinate Nix with `nix.enable = false`, so the darwin role
  leaves `nix.*` alone. Home Manager inside nix-darwin ignores that setting, so
  each darwin host sets the Home Manager `nix.package = pkgs.nix`.
- `mkHost` sets no `networking.hostName` for darwin. The Mac or its MDM owns
  the name. The host directory must match `scutil --get LocalHostName`.
- nix-darwin manages Homebrew casks with `cleanup = "none"`, so brews that IT
  installs stay.
- In Vicinae shortcuts on macOS, `super` is the physical Control key and
  `control` is Command.

`OUT_OF_BAND_CONFIG.md` lists setup that Nix can't do: the 1Password CLI
integration and SSH agent, which the shared SSH config depends on, plus macOS
installs and permissions.
