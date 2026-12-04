{ pkgs, ... }:

{
  imports = [
    ./headless.nix
    ../../modules/home/dwmac
    ../../modules/home/karabiner.nix
    ../../modules/home/kitty
    ../../modules/home/raycast.nix
    ../../modules/home/ssh-1password.nix
  ];

  home.packages = [ pkgs.pinentry_mac ];
}
