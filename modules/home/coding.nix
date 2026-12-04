{ config, pkgs, ... }:

let
  pnpm = pkgs.callPackage ./pnpm.nix { };
  pnpmHome =
    if pkgs.stdenv.hostPlatform.isDarwin then
      "${config.home.homeDirectory}/Library/pnpm"
    else
      "${config.xdg.dataHome}/pnpm";
in
{
  nix.settings.pure-eval = false;

  home.sessionVariables.PNPM_HOME = pnpmHome;
  home.sessionPath = [
    "${pnpm}/bin"
    "${pnpmHome}/bin"
  ];

  home.packages = with pkgs; [
    go
    gopls

    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer

    nodejs
    pnpm

    uv

    nixd
  ];
}
