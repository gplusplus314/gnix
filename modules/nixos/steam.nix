{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.gnix.steam.enable = lib.mkEnableOption "Steam";

  config = lib.mkIf config.gnix.steam.enable {
    programs.steam = {
      enable = true;
      extraCompatPackages = with pkgs; [
        proton-ge-bin
        proton-cachyos-bin
      ];
    };
  };
}
