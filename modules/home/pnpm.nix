{
  lib,
  stdenvNoCC,
  fetchurl,
  pnpm,
}:

let
  version = "12.26.0";
  platform = stdenvNoCC.hostPlatform;
  target =
    "${platform.node.platform}-${platform.node.arch}" + lib.optionalString platform.isLinux "-musl";
  # Upstream's Linux musl binaries are statically linked and run on NixOS.
  hashes = {
    darwin-arm64 = "3b71a8a0cf3f1bdb8d65c2d06bf54575201ee4a62b7ec568e874af5c31022760";
    darwin-x64 = "8d224eb669a321628a167a4dc0dcacbf25d3aea446b67683f8340aa7858e8805";
    linux-arm64-musl = "d90eb5287fe7adc27467d06388e2aafa37e3982de2ec4eaa08cd710b9b34b7b1";
    linux-x64-musl = "69a290bc5f10574bac61086b969c902f73d979c6a1d81070600ba95408cabbe8";
  };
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
