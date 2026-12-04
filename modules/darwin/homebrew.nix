{ lib, pkgs, ... }:

{
  homebrew = {
    enable = true;
    onActivation.cleanup = "none";
    casks = [
      "karabiner-elements"
      "obsidian"
    ]
    ++ lib.optional pkgs.stdenv.hostPlatform.isAarch64 "vicinae";
  };
}
