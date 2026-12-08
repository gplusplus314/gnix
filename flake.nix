{
  description = "g's cross-platform Nix config (NixOS, nix-darwin, and home-manager)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    lazyvim = {
      url = "github:pfassina/lazyvim-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vicinae.url = "github:vicinaehq/vicinae";

    vicinae-extensions = {
      url = "github:vicinaehq/extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pia-desktop.url = "github:gplusplus314/pia-desktop.nix";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nix-darwin,
      ...
    }@inputs:
    let
      gnixInputs = inputs;

      mkHome =
        {
          system,
          user,
          modules,
          inputs ? gnixInputs,
        }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs (
            { inherit system; } // (import ./modules/common/nixpkgs.nix { inputs = gnixInputs; }).nixpkgs
          );
          extraSpecialArgs = {
            inherit inputs user;
            gnix = self;
          };
          modules = modules ++ [
            (
              { lib, pkgs, ... }:
              {
                nix.package = lib.mkDefault pkgs.nix;
              }
            )
          ];
        };

      # Username, home dir, and system come from the environment (needs
      # --impure), for remote boxes and devcontainers where they aren't known
      # in advance.
      mkPortable =
        profile:
        mkHome {
          system = builtins.currentSystem;
          user = builtins.getEnv "USER";
          modules = [
            profile
            {
              home.username = builtins.getEnv "USER";
              home.homeDirectory = builtins.getEnv "HOME";
            }
          ];
        };

      mkPreCommit =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        inputs.git-hooks.lib.${system}.run {
          src = ./.;
          hooks = {
            # Same tool `nix fmt` uses.
            treefmt = {
              enable = true;
              packageOverrides.treefmt = pkgs.nixfmt-tree;
            };

            # Scans staged file contents for key-shaped strings.
            ripsecrets.enable = true;

            flake-check = {
              enable = true;
              entry = "nix flake check --no-build";
              pass_filenames = false;
            };

            # This repo is public. Machine identity and secrets belong in a
            # private host repo; refuse paths that look like either. This just
            # reduces silly accidents; it's not foolproof.
            private-paths = {
              enable = true;
              name = "private paths";
              entry = builtins.toString (
                pkgs.writeShellScript "private-paths" ''
                  leaked=()
                  for file in "$@"; do
                    base="''${file##*/}"
                    case "$base" in
                      secrets.nix | .env | .env.* | *.key | *.pem | *.p12 | *.pfx | *.asc | id_rsa* | id_ecdsa* | id_ed25519*)
                        leaked+=("$file")
                        continue
                        ;;
                    esac
                    case "$file" in
                      hosts/* | secrets/* | */secrets/*)
                        leaked+=("$file")
                        ;;
                    esac
                  done
                  if ((''${#leaked[@]})); then
                    echo "these staged paths look machine-specific or secret:" >&2
                    printf '  %s\n' "''${leaked[@]}" >&2
                    echo "if a path is a false positive, commit with --no-verify" >&2
                    exit 1
                  fi
                ''
              );
            };
          };
        };

      mkDevShell =
        system:
        let
          pre-commit = mkPreCommit system;
        in
        nixpkgs.legacyPackages.${system}.mkShell {
          inherit (pre-commit) shellHook;
          buildInputs = pre-commit.enabledPackages;
        };

      mkApps =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          app = description: drv: {
            type = "app";
            program = nixpkgs.lib.getExe drv;
            meta.description = description;
          };

          portableDrv = pkgs.writeShellApplication {
            name = "gnix-portable";
            runtimeEnv.GNIX_FLAKE = "${self}";
            text = builtins.readFile ./scripts/portable.sh;
          };

          temporaryDrv = pkgs.writeShellApplication {
            name = "gnix-temporary";
            runtimeInputs = [
              pkgs.git
              pkgs.jq
              pkgs.curl
              pkgs.coreutils
            ];
            text = builtins.readFile ./scripts/temporary.sh;
          };

          applyDrv = pkgs.writeShellApplication {
            name = "gnix-apply";
            runtimeInputs = [
              pkgs.git
              portableDrv
              temporaryDrv
              (
                if pkgs.stdenv.hostPlatform.isDarwin then
                  nix-darwin.packages.${system}.darwin-rebuild
                else
                  pkgs.nixos-rebuild
              )
            ];
            text = builtins.readFile ./scripts/apply.sh;
          };

          updateDrv = pkgs.writeShellApplication {
            name = "gnix-update";
            runtimeInputs = [
              pkgs.git
              pkgs.gawk
              pkgs.coreutils
              pkgs.curl
              pkgs.jq
              applyDrv
            ];
            excludeShellChecks = [
              "SC2016"
              "SC2329"
            ];
            text = builtins.readFile ./scripts/update.sh;
          };
        in
        rec {
          apply = app "Rebuild this machine's host flake, or apply the portable config" applyDrv;
          portable = app "Apply the portable home config" portableDrv;
          temporary = app "Check temporary workarounds; fail if one has expired" temporaryDrv;
          update = app "Update gnix and this host's inputs, apply, commit and push the locks" updateDrv;
          default = apply;
        };
    in
    {
      formatter = {
        x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;
        aarch64-darwin = nixpkgs.legacyPackages.aarch64-darwin.nixfmt-tree;
      };

      # `nix develop` installs the pre-commit hooks.
      devShells = {
        x86_64-linux.default = mkDevShell "x86_64-linux";
        aarch64-darwin.default = mkDevShell "aarch64-darwin";
      };

      apps = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-darwin" ] mkApps;

      # Named role profiles for the private hosts repo to import without
      # knowing this repo's layout.
      nixosModules = {
        desktop = ./profiles/nixos/desktop.nix;
      };

      darwinModules = {
        desktop = ./profiles/darwin/desktop.nix;
      };

      homeModules = {
        headless = ./profiles/home/headless.nix;
        darwin = ./profiles/home/darwin.nix;
        linux-desktop = ./profiles/home/linux-desktop.nix;
      };

      # Built by the portable app. Machine-specific entries should be in
      # private host repos, not here.
      #   portable               = headless CLI, any OS
      #   portable-darwin        = macOS with GUI apps
      #   portable-linux-desktop = Linux KDE Plasma desktop
      homeConfigurations = {
        portable = mkPortable ./profiles/home/headless.nix;
        portable-darwin = mkPortable ./profiles/home/darwin.nix;
        portable-linux-desktop = mkPortable ./profiles/home/linux-desktop.nix;
      };

      # Read by scripts/temporary.sh.
      lib.temporary = (import ./modules/common/temporary { inputs = gnixInputs; }).status;

      # Entry point for a private per-host flake, whose whole flake.nix is:
      #
      #   outputs = { gnix, ... }@inputs: gnix.lib.mkHost {
      #     inherit inputs;
      #     hostName = "<hostname>";
      #     nixos = ./default.nix;
      #   };
      #
      # `inputs` (optional) are the host flake's own inputs, merged over this
      # flake's.
      #
      # `nixos` (a NixOS module) should configure
      # nixosConfigurations.<hostname>.
      #
      # `darwin` (a nix-darwin module) should configure
      # darwinConfigurations.<hostname>. networking.hostName is left unset.
      #
      # `home` ({ user, system, modules }, or standalone home-manager for
      # non-NixOS machines) should configure
      # homeConfigurations.<user>@<hostname>; its modules list may name this
      # flake's homeModules by string (e.g. "linux-desktop") alongside ordinary
      # modules. Host modules get the merged `inputs` and this flake as `gnix`
      # via specialArgs.
      lib.mkHost =
        {
          hostName,
          nixos ? null,
          darwin ? null,
          home ? null,
          inputs ? { },
        }:
        let
          hostInputs = gnixInputs // inputs;

          nixosConfigurations = nixpkgs.lib.optionalAttrs (nixos != null) {
            ${hostName} = nixpkgs.lib.nixosSystem {
              specialArgs = {
                inputs = hostInputs;
                gnix = self;
              };
              modules = [
                { networking.hostName = nixpkgs.lib.mkDefault hostName; }
                nixos
              ];
            };
          };

          darwinConfigurations = nixpkgs.lib.optionalAttrs (darwin != null) {
            ${hostName} = nix-darwin.lib.darwinSystem {
              specialArgs = {
                inputs = hostInputs;
                gnix = self;
              };
              modules = [ darwin ];
            };
          };

          homeConfigurations = nixpkgs.lib.optionalAttrs (home != null) {
            "${home.user}@${hostName}" = mkHome {
              inherit (home) system user;
              inputs = hostInputs;
              modules = map (m: if builtins.isString m then self.homeModules.${m} else m) home.modules;
            };
          };

          # Refuse to build a host with gnix.debug.enable left on (see
          # modules/nixos/debug.nix). Forces the host's config.
          debugOn = nixos != null && nixosConfigurations.${hostName}.config.gnix.debug.enable;

          mkDebugCheck =
            system:
            if !debugOn then
              nixpkgs.legacyPackages.${system}.runCommand "gnix-debug-disabled" { } "touch $out"
            else
              throw "gnix.debug.enable is set on ${hostName}";
        in
        {
          inherit nixosConfigurations darwinConfigurations homeConfigurations;

          checks = {
            x86_64-linux.debug-disabled = mkDebugCheck "x86_64-linux";
            aarch64-darwin.debug-disabled = mkDebugCheck "aarch64-darwin";
          };

          inherit (self) formatter;
        };
    };
}
