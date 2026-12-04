# gnix - Gerry's Nixified Dotfiles

This is a collection of tools and configurations for Linux and macOS that fit my
mental model. I am, in fact, mental.

`gnix` is designed to work with:
- [`gkey`](https://github.com/gplusplus314/gkey), my custom keyboard.
- [`gspace`](https://github.com/gplusplus314/gspace), my custom tiling window
  manager (macOS).

This repo is the public and reusable components of my Nix-powered dotfiles. It
holds the main flake that defines my user environment and provides
`lib.mkHost`, the entry point for host/machine-specific flakes. Machine identity
(hostnames, disk UUIDs, hardware quirks) is in private, per-host flakes that
pull this repo in as an input.

## Installation

```sh
curl -fsSL https://raw.githubusercontent.com/gplusplus314/gnix/main/scripts/install | bash
```

## Hosts

Each machine is a private flake that calls `gnix.lib.mkHost`, cloned into
`hosts/<name>` (gitignored). `nix run` rebuilds the current machine against the
surrounding checkout, so local edits take effect without needing to commit.
`nix run .#update` refreshes the flake inputs and stable pnpm release, applies
the host, then commits and pushes the dependency pins. On macOS it upgrades the
items in the host’s generated Brewfile and fast-forwards and rebuilds the
managed gspace checkout. Commit or stash local gspace edits before updating.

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

- The installer adds Determinate Nix and Homebrew. Determinate owns Nix
  (`nix.enable = false`).
- The Mac owns its hostname. Name the host directory after
  `scutil --get LocalHostName`.
- Set up Xcode before the first `nix run` so gnix can build `gspace`.
  See the [macOS setup steps](OUT_OF_BAND_CONFIG.md#macos).

### Portable (remote machines / devcontainers)

The install script applies the dotfiles on any box Nix runs on, even one without
a host flake. This is appropriate for things like Devcontainers, remote
machines, VMs, and other ephemeral use cases. In a non-interactive shell (CI,
unattended pipe, etc), it installs the headless CLI-only config. Interactively,
asks what you'd like to install.
