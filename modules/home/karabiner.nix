{
  config,
  lib,
  pkgs,
  ...
}:

let
  swap = from: to: {
    from.key_code = from;
    to = [ { key_code = to; } ];
  };

  kittyShortcut = {
    description = "Control-Return opens a Kitty window";
    manipulators = [
      {
        type = "basic";
        from = {
          key_code = "return_or_enter";
          modifiers.mandatory = [ "control" ];
        };
        to = [ { shell_command = "${config.xdg.dataFile."vicinae/scripts/kitty.sh".source}"; } ];
      }
    ];
  };

  karabinerJson = pkgs.writeText "karabiner.json" (
    builtins.toJSON {
      profiles = [
        {
          name = "cmd main";
          complex_modifications.rules = [ kittyShortcut ];
          selected = true;
          virtual_hid_keyboard = {
            country_code = 0;
            keyboard_type_v2 = "ansi";
          };
          devices = [
            {
              # gkey
              identifiers = {
                is_keyboard = true;
                vendor_id = 7504;
                product_id = 24926;
              };
              disable_built_in_keyboard_if_exists = true;
              manipulate_caps_lock_led = false;
              simple_modifications = [
                (swap "left_command" "left_control")
                (swap "left_control" "left_command")
                (swap "right_command" "right_control")
                (swap "right_control" "right_command")
              ];
            }
          ];
        }
        {
          name = "ctrl main";
          complex_modifications.rules = [ kittyShortcut ];
          virtual_hid_keyboard.keyboard_type_v2 = "ansi";
        }
      ];
    }
  );
in
{
  # Copied, not symlinked: Karabiner-Elements rewrites its config file.
  home.activation.karabiner = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/.config/karabiner"
    run install -m 0644 ${karabinerJson} "$HOME/.config/karabiner/karabiner.json"
  '';
}
