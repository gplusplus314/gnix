{
  config,
  lib,
  pkgs,
  ...
}:

{
  homebrew = {
    enable = true;
    onActivation.cleanup = "none";
    greedyCasks = true;
    casks = [
      "karabiner-elements"
      "obsidian"
    ]
    ++ lib.optional pkgs.stdenv.hostPlatform.isAarch64 "vicinae";
  };

  environment.etc."gnix/update.d/10-homebrew".source =
    let
      brew = "${config.homebrew.prefix}/bin/brew";
      brewfile = pkgs.writeText "gnix-Brewfile" config.homebrew.brewfile;
    in
    pkgs.writeShellScript "update-gnix-homebrew" ''
      set -eu
      ${brew} update
      HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_AUTOREMOVE=1 ${brew} bundle install --upgrade --file=${brewfile}
    '';
}
