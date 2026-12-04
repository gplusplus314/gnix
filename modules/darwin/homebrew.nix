{ ... }:

{
  homebrew = {
    enable = true;
    onActivation.cleanup = "none";
    taps = [ "hillyu/tap" ];
    casks = [
      "1password"
      "1password-cli"
      "brave-browser"
      "dwmac"
      "karabiner-elements"
      "obsidian"
      "raycast"
      "visual-studio-code"
    ];
  };
}
