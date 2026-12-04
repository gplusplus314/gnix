{ ... }:

{
  homebrew = {
    enable = true;
    onActivation.cleanup = "none";
    taps = [ "hillyu/tap" ];
    casks = [
      "dwmac"
      "karabiner-elements"
      "obsidian"
      "raycast"
    ];
  };
}
