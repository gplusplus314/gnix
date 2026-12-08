{ pkgs, ... }:

{
  imports = [
    ./headless.nix
    ../../modules/home/firefox.nix
    ../../modules/home/kitty
    ../../modules/home/launcher.nix
    ../../modules/home/vicinae-ocr.nix
    ../../modules/home/mime.nix
    ../../modules/home/plasma
    ../../modules/home/ssh-1password.nix
  ];

  services.gpg-agent.pinentry.package = pkgs.pinentry-qt;

  home.packages = with pkgs; [
    audacity
    libreoffice-qt
    unstable.discord
  ];
}
