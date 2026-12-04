{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux system;
  vicinaeExtensions = inputs.vicinae-extensions.packages.${system};
  vicinae = config.programs.vicinae;
  settingsFile = (pkgs.formats.json { }).generate "vicinae-settings.json" vicinae.settings;
in
{
  imports = [ inputs.vicinae.homeManagerModules.default ];

  programs.vicinae = lib.mkMerge [
    {
      enable = true;
      settings = {
        theme.dark.name = "catppuccin-mocha";
        font.normal.size = 12;
        launcher_window.opacity = 1.0;
        close_on_focus_loss = true;
        pop_to_root_on_close = true;
      };
      # Extension names here: https://github.com/vicinaehq/extensions/tree/main/extensions
      extensions = [ vicinaeExtensions.nix ];
    }

    (lib.mkIf isLinux {
      systemd.enable = true;
      systemd.environment.QT_QUICK_DISABLE_ANIMATIONS = "1";
      extensions = [ vicinaeExtensions.power-profile ];
    })

    (lib.mkIf isDarwin {
      # Keep the publisher-signed app intact so macOS can identify permission requests.
      package = lib.mkIf pkgs.stdenv.hostPlatform.isAarch64 (
        pkgs.writeShellScriptBin "vicinae" ''
          exec /Applications/Vicinae.app/Contents/MacOS/vicinae-cli "$@"
        ''
      );
      launchd.enable = true;
      # Control+Space: on macOS, vicinae's "super" is the Control key.
      settings.global_shortcuts.toggle = "super+space";
      settings.providers.scripts.entrypoints."kitty.sh".shortcut = "super+return";
    })
  ];

  # Vicinae checks this marker before registering a second macOS login item.
  home.activation.vicinaeLoginItem = lib.mkIf (isDarwin && pkgs.stdenv.hostPlatform.isAarch64) (
    lib.hm.dag.entryBetween [ "setupLaunchAgents" ] [ "writeBoundary" ] ''
      run mkdir -p "${config.xdg.stateHome}/vicinae"
      run touch "${config.xdg.stateHome}/vicinae/login-item-registered"
    ''
  );

  # macOS attributes Accessibility requests to the executable started by launchd.
  launchd.agents.vicinae.config = lib.mkIf (isDarwin && pkgs.stdenv.hostPlatform.isAarch64) {
    ProgramArguments = lib.mkForce [ "/Applications/Vicinae.app/Contents/MacOS/Vicinae" ];
    EnvironmentVariables.VICINAE_OVERRIDES = lib.concatStringsSep ":" (
      [ settingsFile ] ++ vicinae.settingOverrides
    );
  };

  xdg.desktopEntries = lib.mkIf isLinux {
    vicinae-toggle = {
      name = "Vicinae Toggle";
      exec = "vicinae toggle";
      noDisplay = true;
      settings.StartupNotify = "false";
    };

    vicinae-switch-windows = {
      name = "Vicinae Switch Windows";
      exec = "vicinae vicinae://launch/wm/switch-windows";
      noDisplay = true;
      settings.StartupNotify = "false";
    };
  };
}
