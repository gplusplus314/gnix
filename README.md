# gnix - Gerry's Nixified Dotfiles

These are my cross-platform dotfiles for NixOS, Linux, and macOS powered by Nix,
Home Manager, and nix-darwin. This replaces
[gdot](https://github.com/gplusplus314/gdot), hence the name `gnix`. It pairs
well with [`gkey`](https://github.com/gplusplus314/gkey), my custom keyboard.
This is a collection of tools and configurations that fit my mental model.

This repo is the public and reusable components of my dotfiles. It holds the
main flake that defines my user environment and the provides `lib.mkHost`, the
entry point for host/machine-specific flakes. Machine identity (hostnames, disk
UUIDs, hardware quirks) are in in private, per-host flakes that pull this repo
in as an input and are what machines actually rebuild against.

## Installation

```sh
curl -fsSL https://raw.githubusercontent.com/gplusplus314/gnix/main/scripts/install | bash
```

## Hosts

Each machine is a private flake that calls `gnix.lib.mkHost`, cloned into
`hosts/<name>` (gitignored). `nix run` rebuilds the current machine against the
surrounding checkout, so local edits take effect without needing to commit.
`nix run .#update` bumps inputs, applies, commits, and pushes the lock files.

### NixOS

```nix
outputs = { gnix, ... }@inputs: gnix.lib.mkHost {
  inherit inputs;
  hostName = "<hostname>";
  nixos = ./default.nix;
};
```

The host imports `gnix.nixosModules.desktop`, with Home Manager on
`gnix.homeModules.linux-desktop`.

### macOS

```nix
outputs = { gnix, ... }@inputs: gnix.lib.mkHost {
  inherit inputs;
  hostName = "<hostname>";
  darwin = ./default.nix;
};
```

The host imports `gnix.darwinModules.desktop`, with Home Manager on
`gnix.homeModules.darwin`.

- Install [Determinate Nix](https://docs.determinate.systems/) and
  [Homebrew](https://brew.sh) first. Determinate owns Nix (`nix.enable = false`).
- The Mac owns its hostname. Name the host directory after
  `scutil --get LocalHostName`.
- After the first `nix run`, finish the macOS steps in
  [OUT_OF_BAND_CONFIG.md](OUT_OF_BAND_CONFIG.md).

### Portable (remote machines / devcontainers)

The install script applies the dotfiles on any box Nix runs on, even one without
a host flake. This is appropriate for things like Devcontainers, remote
machines, VMs, and other ephemeral use cases. In a non-interactive shell (CI,
unattended pipe, etc), it installs the headless CLI-only config. Interactively,
asks what you'd like to install.
