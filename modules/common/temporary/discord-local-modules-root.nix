# gnix-temporary: Discord 1.0.171 can't find discord_desktop_core.
# Cleanup: delete this file.
{
  system = "x86_64-linux";
  package = "discord";
  version = "1.0.171";
  file = "pkgs/by-name/di/discord/linux.nix";
  needle = "localModulesRoot";
  sha = "6199c76f81d2ab0d375f9202e4fbbb65eac20d17";
  patch =
    pkgs:
    pkgs.discord.override {
      unwrappedDiscord = pkgs.discord.unwrappedDiscord.overrideAttrs (old: {
        nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.jq ];
        postInstall = ''
          for app in $out/opt/*/; do
            jq --arg root "''${app}modules" '. + { disableUpdater: true, localModulesRoot: $root }' \
              "$app/resources/build_info.json" > build_info.json
            install -m444 build_info.json "$app/resources/build_info.json"
          done
        ''
        + old.postInstall;
      });
    };
}
