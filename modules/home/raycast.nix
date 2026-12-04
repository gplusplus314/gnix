{ config, pkgs, ... }:

let
  kitty = config.programs.kitty.package;

  script =
    name: title: body:
    pkgs.writeShellScript "raycast-${name}" ''
      # @raycast.schemaVersion 1
      # @raycast.title ${title}
      # @raycast.mode silent
      # @raycast.icon 🐈

      ${body}
    '';

  vimPad = pkgs.writeShellScript "vim-pad" ''
    tmpfile=$(mktemp)
    trap 'rm -f "$tmpfile"' EXIT
    ${config.programs.neovim.finalPackage}/bin/nvim -u "$HOME/.config/vim/vimrc" "$tmpfile"
    ${pkgs.perl}/bin/perl -pe 'chomp if eof' "$tmpfile" | /usr/bin/pbcopy
  '';

  vimPadSession = pkgs.writeText "vim-pad.session" ''
    cd ~
    focus_os_window
    launch --title "Vim Pad" ${vimPad}
  '';
in
{
  xdg.configFile = {
    "raycast/scripts/kitty.sh".source = script "kitty" "Kitty" ''
      exec ${kitty}/bin/kitty --single-instance -d "$HOME"
    '';

    "raycast/scripts/quick-access-terminal.sh".source =
      script "quick-access-terminal" "Kitty Quick Access Terminal"
        ''
          cd "$HOME"
          exec ${kitty}/bin/kitten quick_access_terminal
        '';

    "raycast/scripts/vim-pad.sh".source = script "vim-pad" "Vim Pad" ''
      exec ${kitty}/bin/kitty -o "map=kitty_mod+t no_op" -o tab_bar_min_tabs=2 --session ${vimPadSession}
    '';
  };
}
