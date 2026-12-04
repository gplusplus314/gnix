{
  config,
  lib,
  pkgs,
  ...
}:

let
  copyApps = config.targets.darwin.copyApps;
  kittyApp =
    if copyApps.enable then
      "${config.home.homeDirectory}/${copyApps.directory}/kitty.app"
    else
      "${config.programs.kitty.package}/Applications/kitty.app";
  openKitty = "/usr/bin/open -n -a ${lib.escapeShellArg kittyApp} --args";

  script =
    name: title: body:
    pkgs.writeShellScript "vicinae-${name}" ''
      # @vicinae.schemaVersion 1
      # @vicinae.title ${title}
      # @vicinae.mode silent
      # @vicinae.icon 🐈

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
  xdg.dataFile = {
    "vicinae/scripts/kitty.sh".source = script "kitty" "Kitty" ''
      exec ${openKitty} --single-instance -d "$HOME"
    '';

    "vicinae/scripts/vim-pad.sh".source = script "vim-pad" "Vim Pad" ''
      exec ${openKitty} -o "map=kitty_mod+t no_op" -o tab_bar_min_tabs=2 --session ${vimPadSession}
    '';
  };
}
