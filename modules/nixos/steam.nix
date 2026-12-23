{ config, lib, ... }:

{
  options.gnix.steam.enable = lib.mkEnableOption "Steam";

  config = lib.mkIf config.gnix.steam.enable {
    programs.steam.enable = true;
  };
}
