{ ... }:

{
  homebrew = {
    enable = true;
    # Leaves brews and casks installed outside this list (e.g. by IT) alone.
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
