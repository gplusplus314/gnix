{ user, ... }:

{
  imports = [
    ../../modules/common/nixpkgs.nix
    ../../modules/darwin/defaults.nix
    ../../modules/darwin/homebrew.nix
    ../../modules/darwin/symbolic-hotkeys.nix
  ];

  system.primaryUser = user;

  security.pam.services.sudo_local.touchIdAuth = true;

  programs.fish.enable = true;
}
