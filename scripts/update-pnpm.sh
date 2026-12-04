# Refresh the pinned standalone packages from the stable npm release.
set -euo pipefail
pin=$1
version=$(curl -fsSL --retry 2 https://registry.npmjs.org/pnpm/latest | jq -er '.version | select(test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))')
tmp=$(mktemp "$pin.XXXXXX")
trap 'rm -f "$tmp"' EXIT
curl -fsSL --retry 2 "https://api.github.com/repos/pnpm/pnpm/releases/tags/v$version" |
  jq -e --arg version "$version" --slurpfile previous "$pin" '
    select((.draft or .prerelease) == false and .tag_name == ("v" + $version))
    | .assets as $assets
    | {version: $version, hashes: ($previous[0].hashes | with_entries(
        .key as $platform
        | .value = ([$assets[] | select(.name == ("pnpm-" + $platform + ".tar.gz"))
            | .digest | select(test("^sha256:[a-f0-9]{64}$")) | ltrimstr("sha256:")]
          | if length == 1 then first else error("Missing pnpm digest for " + $platform) end)
      ))}
  ' > "$tmp"
if ! cmp -s "$tmp" "$pin"; then mv "$tmp" "$pin"; fi
