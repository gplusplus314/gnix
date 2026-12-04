{
  config,
  lib,
  options,
  pkgs,
  ...
}:

let
  brewBin = lib.escapeShellArg "${config.homebrew.prefix}/bin";
  user = config.system.primaryUser;
  repo = "github.com/gplusplus314/gspace";
  checkout = "${config.users.users.${user}.home}/src/${repo}";
  git = lib.getExe pkgs.git;
  setup = pkgs.writeShellScript "setup-gspace" ''
    set -euo pipefail
    checkout=${lib.escapeShellArg checkout}
    update=false
    if [[ ''${1:-} == --update ]]; then update=true; fi

    bundle_id() {
      /usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$1"
    }

    if [[ ! -e "$checkout" && ! -L "$checkout" ]]; then
      mkdir -p "$(dirname "$checkout")"
      ${git} clone https://${repo}.git "$checkout"
    fi

    if ! cd -P "$checkout" ||
       [[ $(${git} rev-parse --show-toplevel) != "$PWD" || ! -x build-gspace.sh || ! -f .swift-version ]] ||
       [[ $(bundle_id resources/gspace-info.plist) != com.gplusplus314.gspace ]]; then
      echo "Expected a gspace checkout at $checkout" >&2
      exit 1
    fi

    if [[ -L build ]]; then
      echo "Expected $checkout/build to be inside the gspace checkout" >&2
      exit 1
    fi

    app="$checkout/build/gspace.app"
    cli="$checkout/build/gspace"
    valid_build() {
      [[ -x "$app/Contents/MacOS/gspace" && -x "$cli" ]] &&
        cmp -s "$cli" "$app/Contents/MacOS/gspace-cli" &&
        [[ $(bundle_id "$app/Contents/Info.plist") == com.gplusplus314.gspace ]] &&
        /usr/bin/codesign --verify --strict "$app"
    }

    if $update; then
      if [[ -n $(${git} status --porcelain) ]]; then
        echo "gspace has local changes. Commit or stash them before updating $checkout." >&2
        exit 1
      fi
      ${git} pull --ff-only
    fi

    revision=$(${git} rev-parse HEAD)
    recorded=$(cat build/.gnix-revision 2>/dev/null || true)
    if ! valid_build || { $update && [[ "$recorded" != "$revision" ]]; }; then
      if ! /usr/bin/xcodebuild -checkFirstLaunchStatus; then
        echo "Install and select full Xcode and finish its first-launch setup before building gspace." >&2
        exit 1
      fi

      export PATH=${brewBin}:"''${SWIFTLY_BIN_DIR:-$HOME/.swiftly/bin}":/usr/bin:/bin:/usr/sbin:/sbin:"$PATH"
      if ! command -v swiftly >/dev/null; then
        echo "Install Swiftly with Homebrew before building gspace." >&2
        exit 1
      fi
      if ! swiftly list >/dev/null 2>&1; then
        swiftly init --assume-yes --no-modify-profile --skip-install --quiet-shell-followup
      fi
      swiftly install --assume-yes
      ./build-gspace.sh
      valid_build
      if [[ -z $(${git} status --porcelain) ]]; then
        printf '%s\n' "$revision" > build/.gnix-revision
      fi
      if $update; then
        echo "Built gspace $revision. Reopen gspace to use the updated app if it is running."
      fi
    fi

    if /bin/launchctl print "gui/$(/usr/bin/id -u)" >/dev/null 2>&1; then
      /usr/bin/open -g "$app"
    else
      printf 'Open %s from your macOS desktop to start gspace.\n' "$app"
    fi
  '';
in
{
  config = lib.optionalAttrs (options ? home-manager) {
    homebrew.brews = [ "swiftly" ];
    environment.etc."gnix/update.d/20-gspace".source = pkgs.writeShellScript "update-gnix-gspace" ''
      exec ${setup} --update
    '';
    home-manager.users.${user} = { lib, ... }: {
      home.sessionPath = [ "${checkout}/build" ];
      home.activation.gspace = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${setup}
      '';
    };
  };
}
