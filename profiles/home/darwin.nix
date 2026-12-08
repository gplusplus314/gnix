{ pkgs, ... }:

{
  imports = [
    ./headless.nix
    ../../modules/home/karabiner.nix
    ../../modules/home/kitty
    ../../modules/home/launcher.nix
    ../../modules/home/vicinae-ocr.nix
    ../../modules/home/ssh-1password.nix
    ../../modules/home/vicinae-scripts.nix
  ];

  home.packages = [ pkgs.pinentry_mac ];
}
