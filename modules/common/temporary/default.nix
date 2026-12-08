{ inputs }:

let
  inherit (inputs.nixpkgs) lib;
  src = inputs.nixpkgs-unstable;

  workarounds = lib.mapAttrsToList (
    name: _: import ./${name} // { id = lib.removeSuffix ".nix" name; }
  ) (removeAttrs (builtins.readDir ./.) [ "default.nix" ]);

  signals = pkgs: w: {
    versionChanged = pkgs.${w.package}.version != w.version;
    needleFound = lib.hasInfix w.needle (builtins.readFile "${src}/${w.file}");
  };

  active =
    pkgs: w:
    let
      s = signals pkgs w;
    in
    pkgs.stdenv.hostPlatform.system == w.system && !s.versionChanged && !s.needleFound;
in
{
  overlays = map (w: final: prev: {
    ${w.package} = if active prev w then w.patch prev else prev.${w.package};
  }) workarounds;

  status = map (
    w:
    let
      pkgs = import src {
        inherit (w) system;
        config.allowUnfree = true;
      };
    in
    {
      inherit (w)
        id
        sha
        package
        version
        file
        needle
        ;
      inherit (src) rev;
      current = pkgs.${w.package}.version;
    }
    // signals pkgs w
  ) workarounds;
}
