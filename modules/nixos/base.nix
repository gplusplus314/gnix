{ ... }:

{
  imports = [ ../common/nixpkgs.nix ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
}
