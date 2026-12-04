{ ... }:

{
  homebrew = {
    enable = true;
    onActivation.cleanup = "none";
    casks = [
      "karabiner-elements"
      "obsidian"
    ];
  };
}
