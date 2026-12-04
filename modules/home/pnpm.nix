{
  lib,
  stdenvNoCC,
  fetchurl,
  pnpm,
}:

let
  inherit (builtins.fromJSON (builtins.readFile ./pnpm-release.json)) version hashes;
  platform = stdenvNoCC.hostPlatform;
  target =
    "${platform.node.platform}-${platform.node.arch}" + lib.optionalString platform.isLinux "-musl";
  # Upstream's Linux musl binaries are statically linked and run on NixOS.
in
if lib.versionAtLeast pnpm.version version || !(hashes ? ${target}) then
  pnpm
else
  stdenvNoCC.mkDerivation {
    pname = "pnpm";
    inherit version;
    src = fetchurl {
      url = "https://github.com/pnpm/pnpm/releases/download/v${version}/pnpm-${target}.tar.gz";
      sha256 = hashes.${target};
    };
    sourceRoot = ".";
    dontStrip = true;
    installPhase = ''
      mkdir -p "$out/libexec/pnpm" "$out/bin"
      cp -R pnpm dist "$out/libexec/pnpm/"
      for cmd in pnpm pn pnpx pnx; do
        ln -s "$out/libexec/pnpm/pnpm" "$out/bin/$cmd"
      done
    '';
    meta = {
      inherit (pnpm.meta) description homepage license;
      mainProgram = "pnpm";
    };
  }
