{ lib, ... }:

let
  disabled =
    lib.range 7 37
    ++ [
      40
      41
      46
      48
      50
      51
      53
      54
      57
      59
      60
      61
      62
      63
      65
      70
      71
      79
      80
      81
      96
      97
      98
      118
      160
      162
      175
      181
      182
      184
      190
    ]
    ++ lib.range 222 232;
in
{
  # System Settings > Keyboard > Keyboard Shortcuts.
  system.defaults.CustomUserPreferences."com.apple.symbolichotkeys".AppleSymbolicHotKeys =
    lib.genAttrs (map toString disabled) (_: {
      enabled = false;
    })
    // {
      # Spotlight on ctrl+cmd+space.
      "64" = {
        enabled = true;
        value = {
          type = "standard";
          parameters = [
            32
            49
            1310720
          ];
        };
      };
      "82".enabled = true;
      "164" = {
        enabled = true;
        value = {
          type = "modifier";
          parameters = [
            262144
            4294705151
          ];
        };
      };
      "201" = {
        enabled = true;
        value = {
          type = "standard";
          parameters = [
            99
            8
            786432
          ];
        };
      };
    };
}
