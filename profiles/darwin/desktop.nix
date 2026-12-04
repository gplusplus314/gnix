{ user, ... }:

{
  imports = [ ../../modules/common/nixpkgs.nix ];

  system.primaryUser = user;

  security.pam.services.sudo_local.touchIdAuth = true;

  programs.fish.enable = true;
}
