{ user, ... }:

{
  imports = [
    ../../modules/common/nixpkgs.nix
    ../../modules/darwin/defaults.nix
    ../../modules/darwin/gspace.nix
    ../../modules/darwin/homebrew.nix
    ../../modules/darwin/symbolic-hotkeys.nix
  ];

  system.primaryUser = user;

  security.pam.services.sudo_local.touchIdAuth = true;

  programs.fish.enable = true;
  programs.zsh.enable = false;

  services.jankyborders = {
    enable = true;
    style = "round";
    width = 6.0;
    hidpi = false;
    active_color = "0xff00ff00";
    inactive_color = "0x00000000";
    ax_focus = true;
  };
}
